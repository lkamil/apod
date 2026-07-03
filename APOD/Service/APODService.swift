//
//  APODService.swift
//  APOD
//
//  Networking layer for NASA's Astronomy Picture of the Day API. Performs the
//  raw request and decodes into API models (`APIAstroModel`); domain mapping is
//  the NetworkManager's job.
//

import Foundation


// MARK: - APODServiceRepresentable

protocol APODServiceRepresentable {
    /// Fetches all APOD entries in the inclusive `[startDate, endDate]` range,
    /// as returned by the API (ascending by date).
    func fetch(startDate: Date, endDate: Date) async throws -> [APIAstroModel]
}


// MARK: - APODError

enum APODError: LocalizedError {
    case invalidURL
    case badStatus(Int)
    case decoding(Error)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not build the request URL."
        case .badStatus(let code):
            return "The server returned an error (status \(code))."
        case .decoding:
            return "The response could not be read."
        case .transport(let error):
            return error.localizedDescription
        }
    }
}


// MARK: - APODService

nonisolated struct APODService: APODServiceRepresentable {
    
    private let apiKey = Secrets.apodAPIKey
    private let baseURL = "https://api.nasa.gov/planetary/apod"

    private static let queryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    func fetch(startDate: Date, endDate: Date) async throws -> [APIAstroModel] {
        guard var components = URLComponents(string: baseURL) else {
            throw APODError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "start_date", value: Self.queryDateFormatter.string(from: startDate)),
            URLQueryItem(name: "end_date", value: Self.queryDateFormatter.string(from: endDate)),
            URLQueryItem(name: "thumbs", value: "true"),
            URLQueryItem(name: "api_key", value: apiKey),
        ]
        guard let url = components.url else {
            throw APODError.invalidURL
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(from: url)
        } catch {
            throw APODError.transport(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw APODError.badStatus(http.statusCode)
        }

        do {
            return try JSONDecoder().decode([APIAstroModel].self, from: data)
        } catch {
            throw APODError.decoding(error)
        }
    }
}
