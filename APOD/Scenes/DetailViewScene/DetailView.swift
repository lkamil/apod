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
        }
        .padding()
    }
    
    @ViewBuilder
    private var image: some View {
        AsyncImage(url: item.detailImageURL) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
            case .failure:
                placeholder(systemImage: item.isVideo ? "play.rectangle" : "photo")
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
