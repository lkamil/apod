//
//  RowView.swift
//  APOD
//
//  A single list row. Renders a cached entry (with the green downloaded badge),
//  a downloading entry (spinner), or a "needs connection" placeholder.
//

import SwiftUI

struct RowView: View {

    let row: ListRow

    private let thumbnailSize: CGFloat = 72

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: thumbnailSize, height: thumbnailSize)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(.quaternary, lineWidth: 0.5)
                )

            text

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
}


// MARK: - Text

private extension RowView {

    @ViewBuilder
    var text: some View {
        switch row {
        case .entry(let item):
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(item.displayDate)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if item.isDownloaded {
                        Image(systemName: "arrow.down.square")
                            .font(.caption2)
                            .foregroundStyle(.green)
                            .accessibilityLabel("Downloaded")
                    }
                }
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
            }

        case .downloading(let item):
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(item.displayDate)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityLabel("Downloading")
                }
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
            }

        case .missing:
            VStack(alignment: .leading, spacing: 4) {
                Text(row.displayDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Not downloaded")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Label("Connect to the internet to load this day", systemImage: "wifi.slash")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .labelStyle(.titleAndIcon)
                    .accessibilityHint("Requires an internet connection")
            }
        }
    }
}


// MARK: - Thumbnail

private extension RowView {

    @ViewBuilder
    var thumbnail: some View {
        switch row {
        case .entry(let item):
            if let data = item.imageData, let image = Image(platformData: data) {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder(systemImage: item.isVideo ? "play.rectangle" : "photo")
            }

        case .downloading:
            ZStack {
                Color(.secondarySystemBackground)
                ProgressView()
            }

        case .missing:
            placeholder(systemImage: "icloud.and.arrow.down")
        }
    }

    func placeholder(systemImage: String) -> some View {
        ZStack {
            Color(.secondarySystemBackground)
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
        }
    }
}
