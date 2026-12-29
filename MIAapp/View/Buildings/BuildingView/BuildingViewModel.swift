//
//  BuildingViewModel.swift
//  MIAapp
//
//  Created by Sören Kirchner on 23.10.21.
//

import Foundation
import OSLog
import MIACoreNetworking
import MIACore

@MainActor
class BuildingViewModel: ObservableObject {
    
    @Published
    var detail: LoadingState<BuildingDetail> = .loading
    
    private let buildingFetcher: any BuildingFetching
    private var requestID = UUID()

    init(buildingFetcher: any BuildingFetching = RemoteBuildingFetcher()) {
        self.buildingFetcher = buildingFetcher
    }
}

// MARK: - Load BuildingDetail

extension BuildingViewModel {
    
    func fetchData(for id: Int) async {

        let currentRequest = UUID()
        requestID = currentRequest
        
        do {
            
            let startTime = CFAbsoluteTimeGetCurrent()
            let detail = try await buildingFetcher.getBuildingDetail(for: id)
            Logger.buildingDetail.debug("Fetch Building with id: \(id) - Time Elapsed: \(CFAbsoluteTimeGetCurrent() - startTime)")
            guard !Task.isCancelled, requestID == currentRequest else { return }
            handle(detail: detail)
            Logger.buildingDetail.debug("Handle Building with id: \(id) - Time Elapsed: \(CFAbsoluteTimeGetCurrent() - startTime)")
            
        } catch {
            guard !Task.isCancelled, requestID == currentRequest else { return }
            handleLoadError(error: error)
        }
    }
}
    
extension BuildingViewModel {
    
    private func handle(detail: BuildingDetail) {
        self.detail = .success(detail)
    }
    
    private func handleLoadError(error: ManagerError) {
        self.detail = .error(error)
    }
}
