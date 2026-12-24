//
//  BuildingsListView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 17.10.21.
//

import SwiftUI
import MIACoreUI

struct BuildingsListView: View {

    @EnvironmentObject
    private var buildingsViewModel: BuildingsListViewModel

    @EnvironmentObject
    private var favorites: BookmarksViewModel

    @State
    private var showsFavorites = false

    @State
    private var showsSettings = false

    @AppStorage("homeBuildingCardDisplayMode", store: BuildingsListView.settingsStore)
    private var displayMode: HomeBuildingCardDisplayMode = .textOnPhoto

    @AppStorage("homeBuildingTitleTypeface", store: BuildingsListView.settingsStore)
    private var titleTypeface: HomeBuildingTitleTypeface = .jost

    var body: some View {

        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                Color.miaSurface.ignoresSafeArea()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .topBarLeading) {

                    MIAToolBarLogo()
                        .accessibilityIdentifier("home.header.logo")
                }
                .sharedBackgroundVisibility(.hidden)

                ToolbarItem(placement: .topBarTrailing) {
                    favoritesFilter
                }

                ToolbarSpacer(.fixed, placement: .topBarTrailing)

                ToolbarItem(placement: .topBarTrailing) {
                    settingsButton
                }
            }
            .sheet(isPresented: $showsSettings) {
                HomeBuildingCardSettingsView(displayMode: $displayMode, titleTypeface: $titleTypeface)
            }
    }

    private var settingsButton: some View {

        Button {
            showsSettings = true
        } label: {
            Label("Settings", systemImage: "gearshape")
        }
        .accessibilityIdentifier("home.settings")
    }

    private var favoritesFilter: some View {

        Button {
            showsFavorites.toggle()
        } label: {
            Label("My Favorites", systemImage: showsFavorites ? "bookmark.fill" : "bookmark")
        }
        .tint(showsFavorites ? .red : nil)
        .accessibilityAddTraits(showsFavorites ? .isSelected : [])
        .accessibilityValue(showsFavorites ? Text("On") : Text("Off"))
        .accessibilityIdentifier("home.favorites.filter")
    }

    @ViewBuilder
    private var content: some View {

        if showsFavorites && favorites.state == .loading {

            ProgressView("Loading Favorites")
                .accessibilityIdentifier("home.favorites.loading")
        } else if showsFavorites && favorites.state == .unavailable {

            ContentUnavailableView {
                Label("Favorites Unavailable", systemImage: "icloud.slash")
            } description: {
                Text("Check your iCloud connection and try again.")
            } actions: {

                Button("Try Again") {
                    Task { await favorites.fetch() }
                }
            }
            .accessibilityIdentifier("home.favorites.unavailable")
        } else {
            feed
        }
    }

    @ViewBuilder
    private var feed: some View {

        switch buildingsViewModel.state {

        case .success(let buildings):
            let visibleBuildings = showsFavorites ? buildings.filter { favorites.contains(id: $0.id) } : buildings
            if showsFavorites && visibleBuildings.isEmpty {

                ContentUnavailableView {
                    Label("No Favorites", systemImage: "bookmark")
                } description: {
                    Text("Save buildings from their detail pages to see them here.")
                } actions: {

                    Button("Show All Buildings") {
                        showsFavorites = false
                    }
                }
                .accessibilityIdentifier("home.favorites.empty")
            } else {

                BuildingsListSuccessView(
                    buildings: visibleBuildings,
                    displayMode: displayMode,
                    titleTypeface: titleTypeface
                )
                    .refreshable {

                        if showsFavorites {
                            await favorites.fetch()
                        }
                        await buildingsViewModel.refresh()
                    }
            }

        case .loading:
            MIAActivityIndicator()

        case .error(let error):
            GeometryReader { geometry in

                List {

                    MIAErrorView(error: error)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollBounceBehavior(.always)
                .refreshable {
                    await buildingsViewModel.refresh()
                }
                .accessibilityIdentifier("buildings.error.list")
            }
        }
    }

    private static var settingsStore: UserDefaults? {

        #if DEBUG
        if TestLaunch.isUITesting,
           let suiteName = ProcessInfo.processInfo.environment["MIA_TEST_HOME_CARD_DEFAULTS_SUITE"] {
            return UserDefaults(suiteName: suiteName)
        }
        #endif

        return nil
    }
}
