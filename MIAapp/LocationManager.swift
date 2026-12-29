//
//  LocationManager.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 10.07.24.
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {

    private var locationManager: CLLocationManager?
    
    @Published 
    var location: CLLocation? = nil

    override init() {

        super.init()
        #if DEBUG
        if TestLaunch.usesIsolatedServices {

            location = .leipzig
            return
        }
        #endif

        let manager = CLLocationManager()
        locationManager = manager
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {

        guard let location = locations.last else { return }
        Task { @MainActor [weak self] in
            self?.location = location
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {

        print("Failed to get user location: \(error.localizedDescription)")
    }
}
