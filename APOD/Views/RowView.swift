//
//  APODRowView.swift
//  APOD
//
//  A single row in the APOD list: thumbnail + date + title.
//

import SwiftUI

struct RowView: View {
    
    let item: AstroModel

    private let thumbnailSize: CGFloat = 72

    var body: some View {
        content
    }
}


// MARK: - Views

private extension RowView {
    
    private var content: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: thumbnailSize, height: thumbnailSize)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(.quaternary, lineWidth: 0.5)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(item.displayDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private var thumbnail: some View {
        AsyncImage(url: item.thumbnailImageURL) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholder(systemImage: item.isVideo ? "play.rectangle" : "photo")
            case .empty:
                ZStack {
                    Color(.secondarySystemBackground)
                    ProgressView()
                }
            @unknown default:
                placeholder(systemImage: "photo")
            }
        }
    }

    private func placeholder(systemImage: String) -> some View {
        ZStack {
            Color(.secondarySystemBackground)
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
        }
    }
}
