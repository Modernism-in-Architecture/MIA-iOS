//
//  MIAMapViewModel.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 06.11.24.
//

import SwiftUI
import MapKit
import MIACore

@MainActor
final class MIAMapViewModel: ObservableObject {

    @Published
    var cameraPosition: MapCameraPosition = .userLocation(fallback: .leipzig)

    func setCameraPosition(to mapItem: any MapItemProtocol) {
        cameraPosition = .camera(.init(centerCoordinate: mapItem.coordinate, distance: .defaultCameraDistance))
    }
}
