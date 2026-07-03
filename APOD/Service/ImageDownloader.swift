//
//  ImageDownloader.swift
//  APOD
//
//  Downloads raw image bytes for caching. Returns nil on any failure so the
//  caller can degrade gracefully (entry shown without a cached image).
//

import Foundation

protocol ImageDownloading: Sendable {
    func data(from url: URL) async -> Data?
}

nonisolated struct ImageDownloader: ImageDownloading {
    func data(from url: URL) async -> Data? {
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return nil
            }
            return data
        } catch {
            return nil
        }
    }
}
