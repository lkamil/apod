//
//  ListViewModel.swift
//  APOD
//
//  Drives the day-driven, newest-first list. Metadata is fetched fast so the
//  list appears immediately; images download in background batches and an entry
//  is persisted only once it is *complete* (image cached, or a video). Rows show
//  a spinner while downloading, then the downloaded badge. Incomplete entries
//  are never persisted (and any legacy incomplete ones are pruned), so offline
//  browsing shows only fully-downloaded entries plus placeholders.
//

import Foundation
import SwiftData

@Observable
@MainActor
final class ListViewModel {

    private(set) var rows: [ListRow] = []
    private(set) var isLoading = false        // initial / refresh load
    private(set) var isLoadingMore = false     // pagination load
    private(set) var isOffline = false
    /// True once offline pagination has exhausted the cached entries.
    private(set) var offlineEndReached = false
    var errorMessage: String?

    /// How many days make up one page / the initial load.
    private let pageSize = 10
    /// How many images to download concurrently per batch.
    private let downloadBatchSize = 3
    /// The earliest date APOD has data for.
    private let apodEpoch: Date = {
        var components = DateComponents()
        components.year = 1995
        components.month = 6
        components.day = 16
        return Calendar.utc.date(from: components) ?? .distantPast
    }()

    @ObservationIgnored private let networkManager: NetworkManaging
    @ObservationIgnored private let imageDownloader: ImageDownloading
    @ObservationIgnored private var modelContext: ModelContext?
    /// The `end_date` for the next window to fetch. Walks backwards in time.
    @ObservationIgnored private var nextEndDate = Date()
    private(set) var canLoadMore = true

    // MARK: - Init

    init(
        networkManager: NetworkManaging = NetworkManager(),
        imageDownloader: ImageDownloading = ImageDownloader()
    ) {
        self.networkManager = networkManager
        self.imageDownloader = imageDownloader
    }

    /// Injects the SwiftData context from the view. Idempotent.
    func configure(context: ModelContext) {
        guard modelContext == nil else { return }
        modelContext = context
        pruneIncomplete()
    }

    /// Loads the first window. No-op if we already have rows.
    func loadInitial() async {
        guard rows.isEmpty, !isLoading, modelContext != nil else { return }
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


// MARK: - Loading

private extension ListViewModel {

    func load(reset: Bool) async {
        guard modelContext != nil else { return }
        if reset {
            isLoading = true
            nextEndDate = Date()
            canLoadMore = true
            offlineEndReached = false
        } else {
            isLoadingMore = true
        }
        errorMessage = nil
        defer {
            isLoading = false
            isLoadingMore = false
        }

        let calendar = Calendar.utc
        let endDate = nextEndDate
        if endDate < apodEpoch {
            canLoadMore = false
            return
        }
        var startDate = calendar.date(byAdding: .day, value: -(pageSize - 1), to: endDate) ?? apodEpoch
        if startDate < apodEpoch { startDate = apodEpoch }

        // 1. Fetch just the metadata (fast, in memory) so the list renders now.
        let metadata = await fetchMetadata(startDate: startDate, endDate: endDate, allowRetry: reset)
        let metadataByDate = Dictionary(metadata.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        // 2. Build this window's rows: cached entries, downloading, or placeholders.
        let windowRows = buildRows(startDate: startDate, endDate: endDate, metadataByDate: metadataByDate)

        // Offline pagination: stop once cached entries run out instead of
        // appending endless placeholder windows — the view shows a footer.
        if !reset, isOffline, !windowRows.contains(where: \.isEntry) {
            offlineEndReached = true
            canLoadMore = false
            return
        }

        if reset {
            rows = windowRows
        } else {
            let existingIDs = Set(rows.map(\.id))
            rows.append(contentsOf: windowRows.filter { !existingIDs.contains($0.id) })
        }

        // 3. Advance the cursor to the day before the window's earliest day.
        nextEndDate = calendar.date(byAdding: .day, value: -1, to: startDate) ?? apodEpoch
        if nextEndDate < apodEpoch { canLoadMore = false }

        // 4. Download + persist images in background batches (lower priority than
        //    the on-screen display fetches); rows flip to downloaded as they land.
        Task(priority: .utility) { [weak self] in
            await self?.cacheImages(models: metadata)
        }
    }

    /// Fetches the window's metadata (no persistence). Offline/transport
    /// failures return an empty array and flag `isOffline`.
    func fetchMetadata(startDate: Date, endDate: Date, allowRetry: Bool) async -> [AstroModel] {
        let calendar = Calendar.utc
        do {
            let models: [AstroModel]
            do {
                models = try await networkManager.fetchAstroPictures(startDate: startDate, endDate: endDate)
            } catch APODError.badStatus(let code) where code == 400 && allowRetry {
                // Today's image may not be published yet → shift back a day, retry once.
                let shiftedEnd = calendar.date(byAdding: .day, value: -1, to: endDate) ?? endDate
                return await fetchMetadata(startDate: startDate, endDate: shiftedEnd, allowRetry: false)
            }
            isOffline = false
            return models
        } catch {
            if isTransport(error) {
                isOffline = true
            } else {
                errorMessage = (error as? APODError)?.errorDescription ?? error.localizedDescription
            }
            return []
        }
    }

    func buildRows(startDate: Date, endDate: Date, metadataByDate: [String: AstroModel]) -> [ListRow] {
        let calendar = Calendar.utc
        let stored = storedEntities(from: dateString(startDate), to: dateString(endDate))
        var result: [ListRow] = []
        var day = endDate
        while day >= startDate {
            let key = dateString(day)
            if let entity = stored[key] {
                result.append(.entry(AstroModel(entity: entity)))          // complete/cached
            } else if let model = metadataByDate[key] {
                result.append(model.isVideo ? .entry(model) : .downloading(model))
            } else {
                result.append(.missing(dateString: key, date: day))
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return result
    }

    func isTransport(_ error: Error) -> Bool {
        if case APODError.transport = error { return true }
        return error is URLError
    }
}


// MARK: - Image caching (batched)

private extension ListViewModel {

    /// Persists videos immediately (complete) and downloads image entries in
    /// batches, persisting and revealing each only once its image is cached.
    func cacheImages(models: [AstroModel]) async {
        guard modelContext != nil else { return }

        // Videos are complete without an image.
        for model in models where model.isVideo {
            upsert(model, imageData: nil, downloadedAt: Date())
        }

        // Image entries not yet cached.
        let pending = models.filter { !$0.isVideo && storedEntity(for: $0.id) == nil }
        guard !pending.isEmpty else { saveContext(); return }

        let downloader = imageDownloader
        for batch in pending.chunked(into: downloadBatchSize) {
            let downloaded: [(id: String, data: Data?)] = await withTaskGroup(of: (String, Data?).self) { group in
                for model in batch {
                    guard let url = model.thumbnailImageURL else { continue }
                    group.addTask { (model.id, await downloader.data(from: url)) }
                }
                var collected: [(String, Data?)] = []
                for await item in group { collected.append((item.0, item.1)) }
                return collected
            }

            let dataByID = Dictionary(downloaded.map { ($0.id, $0.data) }, uniquingKeysWith: { first, _ in first })
            for model in batch {
                if let data = dataByID[model.id] ?? nil {
                    // Complete → persist and reveal as a downloaded entry.
                    upsert(model, imageData: data, downloadedAt: Date())
                    if let entity = storedEntity(for: model.id) {
                        replaceRow(id: model.id, with: .entry(AstroModel(entity: entity)))
                    }
                } else {
                    // Incomplete → never keep it; fall back to a placeholder row.
                    deleteEntity(for: model.id)
                    replaceRow(id: model.id, with: .missing(dateString: model.id, date: model.date))
                }
            }
            saveContext()
        }
    }

    /// Swaps the row with the given id, if present.
    func replaceRow(id: String, with row: ListRow) {
        guard let index = rows.firstIndex(where: { $0.id == id }) else { return }
        rows[index] = row
    }
}


// MARK: - Persistence

private extension ListViewModel {

    func dateString(_ date: Date) -> String {
        APODDateFormatter.utc.string(from: date)
    }

    func storedEntities(from startString: String, to endString: String) -> [String: AstroEntity] {
        guard let context = modelContext else { return [:] }
        let descriptor = FetchDescriptor<AstroEntity>(
            predicate: #Predicate { $0.date >= startString && $0.date <= endString }
        )
        let results = (try? context.fetch(descriptor)) ?? []
        return Dictionary(results.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func storedEntity(for id: String) -> AstroEntity? {
        guard let context = modelContext else { return nil }
        let descriptor = FetchDescriptor<AstroEntity>(predicate: #Predicate { $0.date == id })
        return try? context.fetch(descriptor).first
    }

    func upsert(_ model: AstroModel, imageData: Data?, downloadedAt: Date) {
        guard let context = modelContext else { return }
        if let existing = storedEntity(for: model.id) {
            existing.update(from: model, imageData: imageData, downloadedAt: downloadedAt)
        } else {
            context.insert(AstroEntity(model: model, imageData: imageData, downloadedAt: downloadedAt))
        }
    }

    func deleteEntity(for id: String) {
        guard let context = modelContext, let entity = storedEntity(for: id) else { return }
        context.delete(entity)
    }

    /// Removes any entity that was never fully downloaded (e.g. persisted by an
    /// earlier app version, or an interrupted download).
    func pruneIncomplete() {
        guard let context = modelContext else { return }
        let descriptor = FetchDescriptor<AstroEntity>(predicate: #Predicate { $0.downloadedAt == nil })
        guard let incomplete = try? context.fetch(descriptor), !incomplete.isEmpty else { return }
        incomplete.forEach(context.delete)
        saveContext()
    }

    func saveContext() {
        try? modelContext?.save()
    }
}


// MARK: - Helpers

private extension Array {
    /// Splits the array into chunks of at most `size` elements.
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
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
