//
//  ListView.swift
//  APOD
//
//  Newest-first, infinitely-scrolling list of Astronomy Pictures of the Day.
//

import SwiftUI

struct ListView: View {
    @State private var viewModel = ListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.items.isEmpty {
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
            await viewModel.loadInitial()
        }
    }

    private var list: some View {
        List {
            ForEach(viewModel.items) { item in
                NavigationLink(value: item) {
                    RowView(item: item)
                }
                .onAppear {
                    if item == viewModel.items.last {
                        Task { await viewModel.loadMore() }
                    }
                }
            }

            if viewModel.isLoadingMore {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
            }

            if let errorMessage = viewModel.errorMessage, !viewModel.items.isEmpty {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.refresh()
        }
    }

    @ViewBuilder
    private var emptyState: some View {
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
