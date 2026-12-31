//
//  MIAappApp.swift
//  MIAapp
//
//  Created by Sören Kirchner on 17.10.21.
//

import SwiftUI

@main
struct MIAappApp: App {

    var body: some Scene {
        Self.mainWindow(content: AppRootView())
    }

    // SwiftUI can evaluate the window content on its asynchronous rendering thread.
    private nonisolated static func mainWindow(content: AppRootView) -> some Scene {

        WindowGroup {
            content
        }
    }
}

private struct AppRootView: View {

    @AppStorage(AppAppearance.storageKey, store: AppAppearance.settingsStore)
    private var appearance: AppAppearance = .system

    @StateObject
    var tabController = TabController()

    @StateObject
    var router = MIARouter()

    @StateObject
    var buildingsListViewModel = BuildingsListViewModel()

    @StateObject
    var architectsListViewModel = ArchitectsListViewModel()

    @StateObject
    var cloudKitBookmarksController = BookmarksViewModel()

    var body: some View {

        #if DEBUG
        if TestLaunch.isUnitTestHost {
            Color.clear
        } else {
            appContent
        }
        #else
        appContent
        #endif
    }

    private var appContent: some View {

        ContentView()
            .preferredColorScheme(appearance.colorScheme)
            .environmentObject(tabController)
            .environmentObject(router)
            .environmentObject(buildingsListViewModel)
            .environmentObject(router.mapViewModel)
            .environmentObject(architectsListViewModel)
            .environmentObject(cloudKitBookmarksController)
            .task {

                buildingsListViewModel.fetch()
                architectsListViewModel.fetch()
            }
            .task {
                await cloudKitBookmarksController.fetch()
            }
            #if DEBUG
            .task {

                if let url = TestLaunch.buildingURL {
                    router.open(url)
                }
            }
            #endif
            .onOpenURL { url in
                router.open(url)
            }
    }
}
