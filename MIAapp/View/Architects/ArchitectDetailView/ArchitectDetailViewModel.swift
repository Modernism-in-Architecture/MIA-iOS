//
//  ArchitectViewModel.swift
//  MIAapp
//
//  Created by Sören Kirchner on 08.02.22.
//

import Foundation
import MIACoreNetworking
import MIACore

@MainActor
class ArchitectDetailViewModel: ObservableObject {
    
    @Published
    var architectDetail: LoadingState<ArchitectDetail> = .loading
    
    private let architectsManager = ArchitectsManager()
    private var requestID = UUID()
}
    
extension ArchitectDetailViewModel {
    
    func fetchData(for id: Int) async {

        let currentRequest = UUID()
        requestID = currentRequest
        
        do {
            
            let detail = try await architectsManager.getArchitectDetail(for: id)
            guard !Task.isCancelled, requestID == currentRequest else { return }
            handle(detail: detail)
        } catch let error as ManagerError {
            guard !Task.isCancelled, requestID == currentRequest else { return }
            handleLoadError(error: error)
        } catch {
            guard !Task.isCancelled, requestID == currentRequest else { return }
            handleLoadError(error: .unknown)
        }
    }
    
    private func handle(detail: ArchitectDetail) {
        self.architectDetail = .success(detail)
    }
    
    private func handleLoadError(error: ManagerError) {
        self.architectDetail = .error(error)
    }
}
