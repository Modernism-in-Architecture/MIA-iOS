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
    private var pins: [MapPinGroup] = []

    @State
    private var showsShadow = true

    private let buildings: [MapBuilding]
    private let usesCompactMapLayout: Bool

    init(buildings: [Building], usesCompactMapLayout: Bool) {

        self.buildings = buildings.compactMap(MapBuilding.init)
        self.usesCompactMapLayout = usesCompactMapLayout
    }

    var body: some View {

        GeometryReader { geometry in

            MapReader { proxy in

                map
                    .onMapCameraChange(frequency: .onEnd) { context in

                        viewport.camera = context.camera
                        viewport.rect = context.rect
                        updatePins(width: geometry.size.width, proxy: proxy)
                    }
                    .onChange(of: geometry.size) {
                        updatePins(width: geometry.size.width, proxy: proxy)
                    }
                    .onChange(of: buildings) {
                        updatePins(width: geometry.size.width, proxy: proxy)
                    }
            }
            .mapScope(mapScope)
        }
    }

    private var map: some View {

        Map(
            position: $mapViewModel.cameraPosition,
            bounds: MapCameraBounds(minimumDistance: .defaultCameraDistance),
            scope: mapScope
        ) {

            UserAnnotation()

            ForEach(pins) { pin in

                Annotation(pin.count > 1 ? "" : pin.building.name, coordinate: pin.coordinate) {

                    Button {
                        select(pin)
                    } label: {
                        pinLabel(pin)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(pin.count > 1 ? Text("\(pin.count) buildings, zoom in") : Text(pin.building.name))
                    .accessibilityIdentifier(pin.id)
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

    @ViewBuilder
    private func pinLabel(_ pin: MapPinGroup) -> some View {

        if pin.count > 1 {

            MapClusterBadge(count: pin.count)
        } else {
            MIAMapPinView(previewImageURL: pin.building.feedImage, showShadow: showsShadow)
                .id(pin.building.feedImage)
        }
    }

    private func select(_ pin: MapPinGroup) {

        guard var camera = viewport.camera else { return }
        if pin.count > 1 {

            camera.centerCoordinate = pin.coordinate
            camera.distance = max(.defaultCameraDistance, camera.distance / 3)
            withAnimation {
                mapViewModel.cameraPosition = .camera(camera)
            }
        } else {

            mapViewModel.cameraPosition = .camera(camera)
            router.showBuildingDetail(id: pin.building.id)
        }
    }

    private func updatePins(width: CGFloat, proxy: MapProxy) {

        guard let camera = viewport.camera else { return }
        let display = MapPinDisplay(rect: viewport.rect, distance: camera.distance)
        let updated = display.pins(
            for: buildings,
            width: width
        ) { coordinate in
            proxy.convert(coordinate, to: .local)
        }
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
