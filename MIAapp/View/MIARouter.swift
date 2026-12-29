//
//  MIARouter.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 19.05.24.
//

import SwiftUI
import MIACore

@MainActor
final class MIARouter: ObservableObject {

    let mapViewModel = MIAMapViewModel()

    @Published
    var selectedTab: MainScreen = .home

    @Published
    var homePath: [DetailsRoute] = []

    @Published
    var mapPath: [DetailsRoute] = []

    @Published
    var searchPath: [DetailsRoute] = []

    enum MainScreen: Hashable {

        case home
        case map
        case search
    }

    enum DetailsRoute: Hashable {

        case architect(id: Int)
        case building(id: Int)

        @MainActor
        @ViewBuilder
        var view: some View {

            switch self {

            case .architect(let id):
                ArchitectDetailView(id: id)

            case .building(let id):
                BuildingDetailView(id: id)
            }
        }
    }

    func open(_ url: URL) {

        guard let id = Int(url.lastPathComponent) else { return }

        homePath = [.building(id: id)]
        selectedTab = .home
    }

    func showBuildingDetail(id: Int) {
        route(.building(id: id))
    }

    func showArchitectDetail(id: Int) {
        route(.architect(id: id))
    }

    func showMap(with item: any MapItemProtocol) {

        mapViewModel.setCameraPosition(to: item)
        mapPath = []
        selectedTab = .map
    }

    private func route(_ destination: DetailsRoute) {

        switch selectedTab {

        case .home:
            homePath.append(destination)

        case .map:
            mapPath.append(destination)

        case .search:
            searchPath.append(destination)
        }
    }
}
