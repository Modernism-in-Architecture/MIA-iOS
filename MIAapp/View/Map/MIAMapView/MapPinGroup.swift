import MapKit

struct MapPinGroup: Identifiable, Equatable {

    let building: MapBuilding
    let seed: MKMapPoint
    private(set) var center: MKMapPoint
    private(set) var count = 1

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.building == rhs.building
            && lhs.count == rhs.count
            && lhs.center.x == rhs.center.x
            && lhs.center.y == rhs.center.y
    }

    var id: String {
        count > 1 ? "map.cluster.\(building.id)" : "map.pin.\(building.id)"
    }

    var coordinate: CLLocationCoordinate2D {

        guard count > 1 else { return building.coordinate }
        let width = MKMapRect.world.width
        let x = center.x - floor(center.x / width) * width
        return MKMapPoint(x: x, y: center.y).coordinate
    }

    init(building: MapBuilding, point: MKMapPoint? = nil) {

        self.building = building
        seed = point ?? building.point
        center = seed
    }

    mutating func add(_ point: MKMapPoint, weight: Int = 1) {

        count += weight
        let fraction = Double(weight) / Double(count)
        center.x += (point.x - center.x) * fraction
        center.y += (point.y - center.y) * fraction
    }
}
