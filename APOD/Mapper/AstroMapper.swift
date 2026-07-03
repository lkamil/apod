//
//  AstroMapper.swift
//

import Foundation


// MARK: - AstroMapping

protocol AstroMapping {
    func map(_ apiModel: APIAstroModel) -> AstroModel
    func map(_ apiModels: [APIAstroModel]) -> [AstroModel]
}


// MARK: - AstroMapper

nonisolated struct AstroMapper: AstroMapping {

    func map(_ apiModel: APIAstroModel) -> AstroModel {
        let mediaType = MediaType(apiValue: apiModel.mediaType)
        return AstroModel(
            id: apiModel.date,
            date: Self.apiDateFormatter.date(from: apiModel.date),
            title: apiModel.title,
            explanation: apiModel.explanation,
            mediaType: mediaType,
            thumbnailImageURL: thumbnailImageURL(for: apiModel, mediaType: mediaType),
            detailImageURL: detailImageURL(for: apiModel, mediaType: mediaType),
            mediaURL: URL(string: apiModel.url),
            copyright: normalizedCopyright(apiModel.copyright)
        )
    }

    func map(_ apiModels: [APIAstroModel]) -> [AstroModel] {
        apiModels.map(map)
    }
}


// MARK: - Helper

private extension AstroMapper {
    
    private static let apiDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    // Videos have no direct image, so fall back to the API-provided
    // `thumbnail_url` (requested via `thumbs=true`).
    private func thumbnailImageURL(for apiModel: APIAstroModel, mediaType: MediaType) -> URL? {
        if mediaType == .video {
            return apiModel.thumbnailURL.flatMap(URL.init(string:))
        }
        return URL(string: apiModel.url)
    }

    // Prefer the HD image for the detail view; fall back to the thumbnail for videos.
    private func detailImageURL(for apiModel: APIAstroModel, mediaType: MediaType) -> URL? {
        if mediaType == .video {
            return apiModel.thumbnailURL.flatMap(URL.init(string:))
        }
        return URL(string: apiModel.hdurl ?? apiModel.url)
    }

    private func normalizedCopyright(_ copyright: String?) -> String? {
        guard let trimmed = copyright?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
