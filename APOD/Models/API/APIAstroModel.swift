//
//  APIAstroModel.swift
//  

import Foundation

nonisolated struct APIAstroModel: Decodable {
    let date: String
    let title: String
    let explanation: String
    let url: String
    let hdurl: String?
    let mediaType: String
    let thumbnailURL: String?
    let copyright: String?
    let serviceVersion: String?

    enum CodingKeys: String, CodingKey {
        case date, title, explanation, url, hdurl, copyright
        case mediaType = "media_type"
        case thumbnailURL = "thumbnail_url"
        case serviceVersion = "service_version"
    }
}
