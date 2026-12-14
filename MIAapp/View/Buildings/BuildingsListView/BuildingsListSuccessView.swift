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

    private let columns = [GridItem(.adaptive(minimum: 300, maximum: 400))]

    var body: some View {

        ScrollView {

            LazyVGrid(columns: columns, alignment: .leading, spacing: 20) {

                ForEach(buildings) { building in

                    NavigationLink(value: MIARouter.DetailsRoute.building(id: building.id)) {
                        BuildingsListCellView(building: building, searchText: "")
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}
