//
//  ListView.swift
//  APOD
//
//  Newest-first, infinitely-scrolling list of Astronomy Pictures of the Day,
//  backed by an offline SwiftData cache with placeholders for missing days.
//

import SwiftUI
import SwiftData

struct ListView: View {

    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = ListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.rows.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Astronomy Picture of the Day")
            .navigationDestination(for: AstroModel.self) { item in
                DetailView(item: item)
            }
        }
        .task {
            viewModel.configure(context: modelContext)
            await viewModel.loadInitial()
        }
    }
}


// MARK: - Views

private extension ListView {

    var list: some View {
        List {
            if viewModel.isOffline {
                offlineBanner
            }

            ForEach(viewModel.rows) { row in
                rowContent(for: row)
                    .onAppear {
                        if row == viewModel.rows.last {
                            Task { await viewModel.loadMore() }
                        }
                    }
            }

            if viewModel.offlineEndReached {
                offlineEndFooter
            } else if viewModel.isLoadingMore {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.refresh()
        }
    }

    // Rows backed by an entry are tappable; placeholders have no detail.
    @ViewBuilder
    func rowContent(for row: ListRow) -> some View {
        if let item = row.model {
            NavigationLink(value: item) {
                RowView(row: row)
            }
        } else {
            RowView(row: row)
        }
    }

    var offlineBanner: some View {
        Label("You're offline — showing downloaded entries", systemImage: "wifi.slash")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .listRowSeparator(.hidden)
    }

    var offlineEndFooter: some View {
        VStack(spacing: 6) {
            Image(systemName: "wifi.slash")
                .foregroundStyle(.secondary)
            Text("Connect to the internet to load new entries")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical, 8)
        .listRowSeparator(.hidden)
    }

    @ViewBuilder
    var emptyState: some View {
        if viewModel.isLoading {
            ProgressView("Loading…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = viewModel.errorMessage {
            ContentUnavailableView {
                Label("Couldn’t load pictures", systemImage: "exclamationmark.triangle")
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Try Again") {
                    Task { await viewModel.refresh() }
                }
            }
        } else {
            ContentUnavailableView("No Pictures", systemImage: "photo.on.rectangle")
        }
    }
}

#Preview {
    ListView()
}
