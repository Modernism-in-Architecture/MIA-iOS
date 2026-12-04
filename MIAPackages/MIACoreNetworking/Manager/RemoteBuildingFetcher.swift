//
//  RemoteBuildingFetcher.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 07.07.23.
//

import Foundation
import OSLog
import MIACore

// MARK: - RemoteBuildingFetcher

public protocol BuildingFetching: Sendable {

    func getBuildings() async throws(ManagerError) -> [Building]
    func getBuildingDetail(for id: Int) async throws(ManagerError) -> BuildingDetail
}

public final class RemoteBuildingFetcher: BuildingFetching {
    
    private let session: URLSession?

    public init(session: URLSession? = nil) {
        self.session = session
    }

    public func getBuildings() async throws(ManagerError) -> [Building] {

        let result = await MIAClient.fetch(.buildings, session: session)
        
        switch result {
        case .success(let data):
            
            do {
                
                let jsonData = try JSONDecoder().decode(APIBuildings.self, from: data.data)
                return BuildingsMapper().map(jsonData)
            } catch {
                throw ManagerError.unknown
            }

        case .failure(let error):
            throw ManagerError(clientError: error)
        }
    }
    
    public func getBuildingDetail(for id: Int) async throws(ManagerError) -> BuildingDetail {
        
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = await MIAClient.fetch(.building(id: id), session: session)
        Logger.buildingsManager.debug("Load Building with id: \(id) - Time Elapsed: \(CFAbsoluteTimeGetCurrent() - startTime)")

        switch result {
        case .success(let data):
            
            do {
                
                let jsonData = try JSONDecoder().decode(APIBuildingDetail.self, from: data.data)
                Logger.buildingsManager.debug("decoded Building with id: \(id) - Time Elapsed: \(CFAbsoluteTimeGetCurrent() - startTime)")
                
                let business = BuildingsMapper().map(jsonData)
                Logger.buildingsManager.debug("mapped Building with id: \(id) - Time Elapsed: \(CFAbsoluteTimeGetCurrent() - startTime)")
                
                return business
            } catch {
                
                Logger.buildingsManager.debug("\(error)")
                throw ManagerError.unknown
            }

        case .failure(let error):
            Logger.buildingsManager.debug("\(error)")
            throw ManagerError(clientError: error)
        }
    }
}

// MARK: - ManagerError

public enum ManagerError: Error {

    case network
    case unknown

    public init(clientError: ClientError) {
        
        switch clientError {

        case .HTTPClientError(_),
             .HTTPServerError:
            self = .network
            
        case .DecodingError(_),
             .InternalError:
            self = .unknown
        }
    }
}
