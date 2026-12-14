//
//  ContentView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 17.10.21.
//

import SwiftUI

struct ContentView: View {

    @EnvironmentObject
    private var router: MIARouter

    @State
    private var searchText = ""

    var body: some View {

        TabView(selection: $router.selectedTab) {

            Tab("Home", systemImage: "house", value: .home) {
                BuildingsHomeView()
            }

            Tab("Map", systemImage: "map", value: .map) {
                MapHomeView()
            }

            Tab(value: .search, role: .search) {

                NavigationStack(path: $router.searchPath) {

                    CatalogSearchView(query: searchText)
                        .navigationDestination(for: MIARouter.DetailsRoute.self) { destination in
                            destination.view
                        }
                }
                .searchable(text: $searchText, prompt: "Buildings, places, architects")
            }
        }
        .tabViewSearchActivation(.searchTabSelection)
    }
}
