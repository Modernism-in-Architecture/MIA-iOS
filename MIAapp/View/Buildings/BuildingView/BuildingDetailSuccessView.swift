//
//  BuildingDetailSuccessView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 28.05.22.
//

import MapKit
import OSLog
import SwiftUI
import MIACore
import MIACoreNetworking
import MIACoreUI

// MARK: - BuildingDetailSuccessView

struct BuildingDetailSuccessView: View {
    
    // MARK: - Properties
    
    @EnvironmentObject
    var router: MIARouter
  
    @EnvironmentObject
    var mapViewModel: MIAMapViewModel
    
    @EnvironmentObject
    private var buildingsViewModel: BuildingsListViewModel

    @State
    var buildingDetail: BuildingDetail
    
    @State
    private var showShareSheet = false

    @AccessibilityFocusState
    private var titleFocused: Bool
    
    var body: some View {
        
        content
    }
}

// MARK: - Body

private extension BuildingDetailSuccessView {

    var content: some View {
        
        ScrollView {
            
            VStack(alignment: .leading) {
                
                MIAAsyncHeaderImage(url: buildingDetail.feedImageURL, background: Color.miaSurface)
                details
                    .padding()
            }
            .padding(.top, 10)
        }
        .navigationTitle(buildingDetail.name)
        .toolbar {
            
            HStack {
                
                BookmarkToolbarView(id: buildingDetail.id)
                MIAShareView(url: buildingDetail.absoluteURL)
            }
        }
    }
    
    var details: some View {
        
        VStack(alignment: .leading, spacing: 15) {
            
            MIASection("Building") {
                buildingDetails
            }
            MIASection("Architects", ignoreIf: buildingDetail.architects.isEmpty) {
                architectsDetails
            }
            MIASection("Description", ignoreIf: buildingDetail.description.isEmpty) {
                MIAFoldableText(text: buildingDetail.attributedDescription)
            }
            MIASection("History", ignoreIf: buildingDetail.history.isEmpty) {
                MIAFoldableText(text: buildingDetail.attributedHistory)
            }
            MIASection("Location") {
                locationDetail
            }
            MIASection("Impressions", ignoreIf: buildingDetail.galleryImages.isEmpty) {
                
                BuildingDetailGridGalleryView(identifiableImageUrls: buildingDetail.galleryImages) {
                    titleFocused = true
                }
                    .padding(.top, 5)
            }
        }
    }
    
    var buildingDetails: some View {
        
        VStack(alignment: .leading) {
            
            Text(buildingDetail.name)
                .accessibilityIdentifier("building.detail.title")
                .accessibilityFocused($titleFocused)
                .font(.headline)
                .padding(.bottom, 5)
            if !buildingDetail.buildingType.isEmpty {
                Text(buildingDetail.buildingType)
                    .padding(.bottom, 5)
            }
            Text(buildingDetail.address)
            Text(buildingDetail.cityCountry)
            VStack(alignment: .leading) {
                
                if !buildingDetail.todaysUse.isEmpty {
                    Text("Today's Use: \(buildingDetail.todaysUse)")
                }
                if !buildingDetail.yearOfConstruction.isEmpty {
                    Text("Year of Construction: \(buildingDetail.yearOfConstruction)")
                }
            }
            .padding(.top, 5)
        }
    }
    
    var architectsDetails: some View {

        let architects = buildingDetail.architects
        let counts = CatalogSearch.catalogCounts(for: architects, in: buildingsViewModel.state)

        return VStack(spacing: 0) {

            ForEach(architects) { architect in

                if architect.id != architects.first?.id {
                    Divider()
                }

                Button {
                    router.showArchitectDetail(id: architect.id)
                } label: {

                    HStack(spacing: 12) {

                        VStack(alignment: .leading, spacing: 3) {

                            Text(architect.fullName)
                            if let counts = counts[architect.id] {
                                ArchitectCountLabels(counts: counts)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.vertical, 8)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("building.detail.architect.\(architect.id)")
            }
        }
    }

    var locationDetail: some View {

        Button {
            router.showMap(with: buildingDetail)
        } label: {

            VStack(alignment: .leading) {

                BuildingDetailMapView(mapItem: buildingDetail)
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                Label("Show on Map", systemImage: "map")
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("building.showOnMap")
    }
}

//#Preview {
//    BuildingDetailSuccessView(building: .schunckMock, buildingDetail: .schunckMock)
//}
