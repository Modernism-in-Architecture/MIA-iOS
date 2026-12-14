//
//  MIAMapSuccessView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 18.10.21.
//

import MapKit
import SwiftUI
import MIACore

struct MIAMapSuccessView: View {

    @EnvironmentObject
    private var mapViewModel: MIAMapViewModel

    @EnvironmentObject
    private var router: MIARouter

    @Namespace
    private var mapScope

    @State
    private var visibleCamera: MapCamera?

    let buildings: [Building]
    let usesCompactMapLayout: Bool

    var body: some View {

        Map(
            position: $mapViewModel.cameraPosition,
            bounds: MapCameraBounds(minimumDistance: .defaultCameraDistance),
            scope: mapScope
        ) {

            UserAnnotation()

            ForEach(buildings) { building in

                Annotation(building.name, coordinate: building.coordinate) {

                    Button {

                        if let visibleCamera {
                            mapViewModel.cameraPosition = .camera(visibleCamera)
                        }
                        router.showBuildingDetail(id: building.id)
                    } label: {

                        MIAMapPinView(
                            previewImageURL: building.feedImage,
                            showShadow: (visibleCamera?.distance ?? 0) < .shadowDistanceLimit
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(building.name)
                    .accessibilityIdentifier("map.pin.\(building.id)")
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .mapControls {

            if !usesCompactMapLayout {

                MapPitchToggle()
                MapUserLocationButton()
            }
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .continuous) { context in
            visibleCamera = context.camera
        }
        .overlay(alignment: .bottomTrailing) {

            if usesCompactMapLayout {

                VStack(spacing: 8) {

                    MapPitchToggle(scope: mapScope)
                    MapUserLocationButton(scope: mapScope)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .padding(.trailing, 28)
                .padding(.bottom, 44)
            }
        }
        .mapScope(mapScope)
    }
}
