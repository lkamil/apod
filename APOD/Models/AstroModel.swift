//
//  AstroModel.swift
//

import Foundation


// MARK: - MediaType

nonisolated enum MediaType: Hashable {
    case image
    case video
    case unknown

    init(apiValue: String) {
        switch apiValue {
        case "image": self = .image
        case "video": self = .video
        default: self = .unknown
        }
    }

    /// Stable string used to persist the case in SwiftData.
    init(storageValue: String) {
        self.init(apiValue: storageValue)
    }

    var storageValue: String {
        switch self {
        case .image: return "image"
        case .video: return "video"
        case .unknown: return "unknown"
        }
    }
}


// MARK: - AstroModel

nonisolated struct AstroModel: Identifiable, Hashable {
    /// The APOD date string (YYYY-MM-DD) — unique per entry, so it doubles as
    /// the id and as a sort key (lexical order matches chronological order).
    let id: String
    let date: Date?
    let title: String
    let explanation: String
    let mediaType: MediaType
    /// Image shown in the list thumbnail.
    let thumbnailImageURL: URL?
    /// Larger image shown in the detail view.
    let detailImageURL: URL?
    /// Original media URL (used to open videos externally).
    let mediaURL: URL?
    let copyright: String?
    /// Cached image bytes when the entry has been downloaded (images only);
    /// `nil` for videos and for entries not yet cached.
    var imageData: Data?
    /// When the entry was cached locally; `nil` until persisted.
    var downloadedAt: Date?

    var isVideo: Bool { mediaType == .video }

    /// True when the entry's image has been downloaded and cached locally.
    var isDownloaded: Bool { imageData != nil }

    /// Human-friendly date, e.g. "July 3, 2026".
    var displayDate: String {
        guard let date else { return id }
        return date.formatted(.dateTime.month(.wide).day().year())
    }

    // Identity is the date; avoid hashing/comparing the (large) image bytes.
    static func == (lhs: AstroModel, rhs: AstroModel) -> Bool {
        lhs.id == rhs.id && lhs.isDownloaded == rhs.isDownloaded
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
