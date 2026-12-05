//
//  MIADataController.swift
//  MIAapp
//
//  Created by Sören Kirchner on 17.10.21.
//

import CoreLocation
import SwiftUI
import MIACore
import MIACoreNetworking

// MARK: - BuildingsListViewModel

@MainActor
class BuildingsListViewModel: ObservableObject {
        
    @Published
    var state: LoadingState<[Building]> = .loading

    private let buildingFetcher: any BuildingFetching
    
    private var fetchTask: Task<Void, Never>?

    init(buildingFetcher: any BuildingFetching = RemoteBuildingFetcher()) {
        self.buildingFetcher = buildingFetcher
    }
}

// MARK: - Load

extension BuildingsListViewModel {
    
    func fetch() {
        
        state = .loading
        
        fetchTask?.cancel()
        fetchTask = Task {
            await performFetch()
        }
    }
}

// MARK: - Refresh

extension BuildingsListViewModel {
    
    func refresh() async {

        fetchTask?.cancel()
        let task = Task {
            await performFetch()
        }
        fetchTask = task

        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }
}

// MARK: - Load Buildings

private extension BuildingsListViewModel {
    
    func performFetch() async {
        
        do {
            
            let buildings = try await buildingFetcher.getBuildings()
            self.handle(buildings: buildings)
        } catch {
            self.handleLoadError(error: error)
        }
    }
    
    private func handle(buildings: [Building]) {
        
        if Task.isCancelled {
            return
        }
        
        self.state = .success(buildings)
    }
    
    private func handleLoadError(error: ManagerError) {
        
        if Task.isCancelled {
            return
        }
        
        self.state = .error(error)
    }
}

extension BuildingsListViewModel {
    
    func fetchBuildingFor(id: Int) async throws -> BuildingDetail {
        try await buildingFetcher.getBuildingDetail(for: id)
    }
}

