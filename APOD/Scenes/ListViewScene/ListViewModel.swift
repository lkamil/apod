//
//  ListViewModel.swift
//  APOD
//
//  Drives the paged, newest-first list of APOD entries.
//

import Foundation

@Observable
@MainActor
final class ListViewModel {
    
    private(set) var items: [AstroModel] = []
    private(set) var isLoading = false        // initial / refresh load
    private(set) var isLoadingMore = false     // pagination load
    var errorMessage: String?

    /// How many entries make up one page / the initial load.
    private let pageSize = 10
    /// The earliest date APOD has data for.
    private let apodEpoch: Date = {
        var components = DateComponents()
        components.year = 1995
        components.month = 6
        components.day = 16
        return Calendar.utc.date(from: components) ?? .distantPast
    }()

    private let networkManager: NetworkManaging
    /// The `end_date` for the next window to fetch. Walks backwards in time.
    private var nextEndDate = Date()
    private(set) var canLoadMore = true
    
    // MARK: - Init

    init(networkManager: NetworkManaging = NetworkManager()) {
        self.networkManager = networkManager
    }

    /// Loads the first window. No-op if we already have items.
    func loadInitial() async {
        guard items.isEmpty, !isLoading else { return }
        await load(reset: true)
    }

    /// Pull-to-refresh: reset the cursor to today and reload from the top.
    func refresh() async {
        guard !isLoading else { return }
        await load(reset: true)
    }

    /// Loads the next older window when the user scrolls near the bottom.
    func loadMore() async {
        guard canLoadMore, !isLoading, !isLoadingMore else { return }
        await load(reset: false)
    }
}


// MARK: - Helpers

private extension ListViewModel {
   
    func load(reset: Bool) async {
        if reset {
            isLoading = true
            nextEndDate = Date()
            canLoadMore = true
        } else {
            isLoadingMore = true
        }
        errorMessage = nil
        defer {
            isLoading = false
            isLoadingMore = false
        }

        // Window is `pageSize` days ending at nextEndDate (inclusive).
        let calendar = Calendar.utc
        var endDate = nextEndDate

        // Don't request past the APOD epoch.
        if endDate < apodEpoch {
            canLoadMore = false
            return
        }
        var startDate = calendar.date(byAdding: .day, value: -(pageSize - 1), to: endDate) ?? apodEpoch
        if startDate < apodEpoch { startDate = apodEpoch }

        do {
            var fetched: [AstroModel]
            do {
                fetched = try await networkManager.fetchAstroPictures(startDate: startDate, endDate: endDate)
            } catch APODError.badStatus(let code) where code == 400 && reset {
                // Today's image may not be published yet → shift back a day and retry once.
                endDate = calendar.date(byAdding: .day, value: -1, to: endDate) ?? endDate
                startDate = calendar.date(byAdding: .day, value: -(pageSize - 1), to: endDate) ?? apodEpoch
                if startDate < apodEpoch { startDate = apodEpoch }
                fetched = try await networkManager.fetchAstroPictures(startDate: startDate, endDate: endDate)
            }

            // API returns ascending by date; we want newest first. `id` is the
            // YYYY-MM-DD date string, so lexical order matches chronological order.
            let newestFirst = fetched.sorted { $0.id > $1.id }

            let base = reset ? [] : items
            var seen = Set(base.map(\.id))
            var merged = base
            for item in newestFirst where !seen.contains(item.id) {
                merged.append(item)
                seen.insert(item.id)
            }
            items = merged

            // Advance the cursor to the day before the earliest date we just fetched.
            nextEndDate = calendar.date(byAdding: .day, value: -1, to: startDate) ?? apodEpoch
            if nextEndDate < apodEpoch {
                canLoadMore = false
            }
        } catch {
            let message = (error as? APODError)?.errorDescription ?? error.localizedDescription
            errorMessage = message
        }
    }
}


// MARK: - Calendar+UTC

extension Calendar {
    /// A Gregorian calendar pinned to UTC, matching how APOD dates are expressed.
    static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }()
}
