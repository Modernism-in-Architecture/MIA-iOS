//
//  ArchitectsListViewModel.swift
//  MIAapp
//
//  Created by Sören Kirchner on 06.02.22.
//

import Foundation
import MIACore
import MIACoreNetworking

@MainActor
class ArchitectsListViewModel: ObservableObject {
    
    @Published
    var state: LoadingState<[Architect]> = .loading
    
    private let architectsManager = ArchitectsManager()
    
    private var fetchTask: Task<Void, Never>?
}

extension ArchitectsListViewModel {
    
    func fetch() {
        
        self.state = .loading
        
        fetchTask?.cancel()
        fetchTask = Task {
            await performFetch()
        }
    }
}

extension ArchitectsListViewModel {
    
    func refresh() async {
        
        fetchTask?.cancel()
        fetchTask = Task {
            await performFetch()
        }
    }
}

private extension ArchitectsListViewModel {
    
    func performFetch() async {
        
        do {
            
            let architects = try await architectsManager.getArchitects()
            handle(architects: architects)
        } catch {
            handleLoadError(error: error)
        }
    }
    
    private func handle(architects: [Architect]) {
        
        if Task.isCancelled {
            return
        }
        
        self.state = .success(architects)
    }
    
    private func handleLoadError(error: ManagerError) {
        
        if Task.isCancelled {
            return
        }
        
        self.state = .error(error)
    }
}
