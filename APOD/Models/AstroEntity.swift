//
//  AstroEntity.swift
//  APOD
//
//  SwiftData-persisted APOD entry. Only *complete* entries are stored: an image
//  entry must have its cached image (`downloadedAt` set); videos are complete
//  as-is. This keeps offline browsing free of metadata-only rows.
//

import Foundation
import SwiftData

@Model
final class AstroEntity {
    /// APOD date string (YYYY-MM-DD), unique per entry.
    @Attribute(.unique) var date: String
    var title: String
    var explanation: String
    var mediaTypeRaw: String
    var thumbnailImageURLString: String?
    var detailImageURLString: String?
    var mediaURLString: String?
    var copyright: String?
    /// Cached standard image bytes (images only); `nil` for videos.
    @Attribute(.externalStorage) var imageData: Data?
    /// When the entry was cached. `nil` marks an incomplete entry to be pruned.
    var downloadedAt: Date?

    init(
        date: String,
        title: String,
        explanation: String,
        mediaTypeRaw: String,
        thumbnailImageURLString: String?,
        detailImageURLString: String?,
        mediaURLString: String?,
        copyright: String?,
        imageData: Data?,
        downloadedAt: Date?
    ) {
        self.date = date
        self.title = title
        self.explanation = explanation
        self.mediaTypeRaw = mediaTypeRaw
        self.thumbnailImageURLString = thumbnailImageURLString
        self.detailImageURLString = detailImageURLString
        self.mediaURLString = mediaURLString
        self.copyright = copyright
        self.imageData = imageData
        self.downloadedAt = downloadedAt
    }
}


// MARK: - Conversions

extension AstroModel {
    /// Builds a domain model from a persisted entity.
    init(entity: AstroEntity) {
        self.init(
            id: entity.date,
            date: APODDateFormatter.utc.date(from: entity.date),
            title: entity.title,
            explanation: entity.explanation,
            mediaType: MediaType(storageValue: entity.mediaTypeRaw),
            thumbnailImageURL: entity.thumbnailImageURLString.flatMap(URL.init(string:)),
            detailImageURL: entity.detailImageURLString.flatMap(URL.init(string:)),
            mediaURL: entity.mediaURLString.flatMap(URL.init(string:)),
            copyright: entity.copyright,
            imageData: entity.imageData,
            downloadedAt: entity.downloadedAt
        )
    }
}

extension AstroEntity {
    /// Creates a complete entity from a domain model + its downloaded image.
    convenience init(model: AstroModel, imageData: Data?, downloadedAt: Date) {
        self.init(
            date: model.id,
            title: model.title,
            explanation: model.explanation,
            mediaTypeRaw: model.mediaType.storageValue,
            thumbnailImageURLString: model.thumbnailImageURL?.absoluteString,
            detailImageURLString: model.detailImageURL?.absoluteString,
            mediaURLString: model.mediaURL?.absoluteString,
            copyright: model.copyright,
            imageData: imageData,
            downloadedAt: downloadedAt
        )
    }

    /// Updates an existing entity in place from a freshly completed model.
    func update(from model: AstroModel, imageData: Data?, downloadedAt: Date) {
        title = model.title
        explanation = model.explanation
        mediaTypeRaw = model.mediaType.storageValue
        thumbnailImageURLString = model.thumbnailImageURL?.absoluteString
        detailImageURLString = model.detailImageURL?.absoluteString
        mediaURLString = model.mediaURL?.absoluteString
        copyright = model.copyright
        if let imageData { self.imageData = imageData }
        self.downloadedAt = downloadedAt
    }
}
