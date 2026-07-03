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

    var isVideo: Bool { mediaType == .video }

    /// Human-friendly date, e.g. "July 3, 2026".
    var displayDate: String {
        guard let date else { return id }
        return date.formatted(.dateTime.month(.wide).day().year())
    }
}
