//
//  APODDetailView.swift
//  APOD
//
//  Detail screen for a single APOD entry.
//

import SwiftUI

struct DetailView: View {
    let item: AstroModel

    var body: some View {
        ScrollView {
           content
        }
        .navigationTitle(item.displayDate)
        .navigationBarTitleDisplayMode(.inline)
    }
}


// MARK: - Views

private extension DetailView {
    
    private var content: some View {

        VStack(alignment: .leading, spacing: 16) {
            image

            if item.isVideo, let mediaURL = item.mediaURL {
                Link(destination: mediaURL) {
                    Label("Open Video", systemImage: "play.circle.fill")
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(item.displayDate)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(item.title)
                    .font(.title2.bold())
                if let copyright = item.copyright {
                    Text("© \(copyright)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Text(item.explanation)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            if item.isDownloaded, let downloadedAt = item.downloadedAt {
                Divider()
                Label(
                    "Downloaded on \(downloadedAt.formatted(date: .abbreviated, time: .shortened))",
                    systemImage: "arrow.down.square"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
    
    @ViewBuilder
    private var image: some View {
        Group {
            if let data = item.imageData, let cached = Image(platformData: data) {
                // Cached bytes — available offline.
                cached
                    .resizable()
                    .scaledToFit()
            } else if item.isVideo {
                placeholder(systemImage: "play.rectangle")
                    .frame(height: 220)
            } else {
                AsyncImage(url: item.detailImageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                    case .failure:
                        placeholder(systemImage: "photo")
                            .frame(height: 220)
                    case .empty:
                        ZStack {
                            Color(.secondarySystemBackground)
                            ProgressView()
                        }
                        .frame(height: 220)
                    @unknown default:
                        placeholder(systemImage: "photo")
                            .frame(height: 220)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func placeholder(systemImage: String) -> some View {
        ZStack {
            Color(.secondarySystemBackground)
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        }
    }
}
