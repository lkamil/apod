//
//  NetworkManager.swift
//  


import Foundation


// MARK: - NetworkManaging

protocol NetworkManaging {
    /// Fetches APOD entries for the inclusive `[startDate, endDate]` range and
    /// returns them as domain models.
    func fetchAstroPictures(startDate: Date, endDate: Date) async throws -> [AstroModel]
}


// MARK: - NetworkManager

nonisolated struct NetworkManager {
    
    private let service: APODServiceRepresentable
    private let mapper: AstroMapping

    init(service: APODServiceRepresentable = APODService(), mapper: AstroMapping = AstroMapper()) {
        self.service = service
        self.mapper = mapper
    }
}


// MARK: - NetworkManager+NetworkManaging

extension NetworkManager: NetworkManaging {
    
    func fetchAstroPictures(startDate: Date, endDate: Date) async throws -> [AstroModel] {
        let apiModels = try await service.fetch(startDate: startDate, endDate: endDate)
        return mapper.map(apiModels)
    }
}
