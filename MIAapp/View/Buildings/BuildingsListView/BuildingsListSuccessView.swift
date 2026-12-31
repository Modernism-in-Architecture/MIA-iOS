//
//  BuildingsListSuccessView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 28.05.22.
//

import SwiftUI
import MIACore

struct BuildingsListSuccessView: View {

    let buildings: [Building]
    let displayMode: HomeBuildingCardDisplayMode
    let titleTypeface: HomeBuildingTitleTypeface

    private let feedInset: CGFloat = 16

    var body: some View {

        ScrollView {

            BuildingCardGrid(
                buildings: buildings,
                displayMode: displayMode,
                titleTypeface: titleTypeface
            )
            .padding(feedInset)
        }
    }
}

struct BuildingCardGrid: View {

    @EnvironmentObject
    private var favorites: BookmarksViewModel

    let buildings: [Building]
    let displayMode: HomeBuildingCardDisplayMode
    var titleTypeface: HomeBuildingTitleTypeface = .system

    private let columns = [GridItem(.adaptive(minimum: 300, maximum: 400))]
    private let cardSpacing: CGFloat = 20

    var body: some View {

        LazyVGrid(columns: columns, alignment: .leading, spacing: cardSpacing) {

            ForEach(buildings) { building in

                NavigationLink(value: MIARouter.DetailsRoute.building(id: building.id)) {
                    BuildingsListCellView(
                        building: building,
                        searchText: "",
                        displayMode: displayMode,
                        titleTypeface: titleTypeface,
                        isHomeCard: true
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("\(building.name), \(building.city), \(building.country)"))
                .accessibilityValue(favorites.contains(id: building.id) ? Text("Favorite") : Text(""))
                .accessibilityAddTraits(.isLink)
            }
        }
    }
}
