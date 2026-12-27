import MapKit

struct MapPinDisplay {

    let rect: MKMapRect
    let distance: CLLocationDistance

    var showsShadow: Bool {
        distance < .shadowDistanceLimit
    }

    func visibleBuildings(in buildings: [MapBuilding]) -> [MapBuilding] {
        buildings.filter { includes($0.point) }
    }

    func includes(_ point: MKMapPoint) -> Bool {

        guard !rect.isNull, !rect.isEmpty else { return true }

        // Half a viewport of padding on each side, wrapping at the date line.
        let dx = (point.x - rect.midX).remainder(dividingBy: MKMapRect.world.width)
        return abs(dx) <= rect.width && abs(point.y - rect.midY) <= rect.height
    }
}
