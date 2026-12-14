//
//  MIAMapView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 26.07.25.
//

import SwiftUI
import MIACoreUI
import UIKit

struct MIAMapView: View {

    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass

    @EnvironmentObject
    private var buildingsViewModel: BuildingsListViewModel

    private var usesCompactMapLayout: Bool {
        UIDevice.current.userInterfaceIdiom == .phone && horizontalSizeClass == .compact
    }

    var body: some View {

        content
            .safeAreaInset(edge: .top, alignment: .leading, spacing: 0) {

                if usesCompactMapLayout {

                    logo
                        .frame(minHeight: 44)
                        .padding(.leading, 20)
                        .allowsHitTesting(false)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(usesCompactMapLayout ? .hidden : .automatic, for: .navigationBar)
            .toolbar {

                if !usesCompactMapLayout {

                    ToolbarItem(placement: .topBarLeading) {
                        logo
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
            }
    }

    private var logo: some View {

        MIAToolBarLogo()
            .accessibilityIdentifier("map.header.logo")
    }

    @ViewBuilder
    private var content: some View {

        switch buildingsViewModel.state {

        case .success(let buildings):
            MIAMapSuccessView(buildings: buildings, usesCompactMapLayout: usesCompactMapLayout)

        case .loading:
            MIAActivityIndicator()

        case .error(let error):
            MIAErrorView(error: error)
        }
    }
}
