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
    private var viewport = Viewport()

    @State
    private var pins: [MapBuilding] = []

    @State
    private var showsShadow = true

    private let buildings: [MapBuilding]
    private let usesCompactMapLayout: Bool

    init(buildings: [Building], usesCompactMapLayout: Bool) {

        self.buildings = buildings.compactMap(MapBuilding.init)
        self.usesCompactMapLayout = usesCompactMapLayout
    }

    var body: some View {

        map
            .onMapCameraChange(frequency: .onEnd) { context in

                viewport.camera = context.camera
                viewport.rect = context.rect
                updatePins()
            }
            .onChange(of: buildings) {
                updatePins()
            }
            .mapScope(mapScope)
    }

    private var map: some View {

        Map(
            position: $mapViewModel.cameraPosition,
            bounds: MapCameraBounds(minimumDistance: .defaultCameraDistance),
            scope: mapScope
        ) {

            UserAnnotation()

            ForEach(pins) { pin in

                Annotation(pin.name, coordinate: pin.coordinate) {

                    Button {
                        select(pin)
                    } label: {
                        pinLabel(pin)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(pin.name)
                    .accessibilityIdentifier("map.pin.\(pin.id)")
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
    }

    private func pinLabel(_ pin: MapBuilding) -> some View {

        MIAMapPinView(previewImageURL: pin.feedImage, showShadow: showsShadow)
            .id(pin.feedImage)
    }

    private func select(_ pin: MapBuilding) {

        guard let camera = viewport.camera else { return }
        mapViewModel.cameraPosition = .camera(camera)
        router.showBuildingDetail(id: pin.id)
    }

    private func updatePins() {

        guard let camera = viewport.camera else { return }
        let display = MapPinDisplay(rect: viewport.rect, distance: camera.distance)
        let updated = display.visibleBuildings(in: buildings)
        if pins != updated {
            pins = updated
        }
        showsShadow = display.showsShadow
    }

    // Navigation needs the exact camera even when the displayed pins stay the same.
    private final class Viewport {

        var camera: MapCamera?
        var rect = MKMapRect.null
    }
}
