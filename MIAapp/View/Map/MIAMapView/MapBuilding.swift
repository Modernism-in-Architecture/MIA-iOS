import MapKit
import MIACore

// Building equality only compares IDs. A refreshed catalog can change the pin itself.
struct MapBuilding: Identifiable, Equatable {

    let id: Int
    let name: String
    let feedImage: URL?
    let coordinate: CLLocationCoordinate2D
    let point: MKMapPoint

    init?(_ building: Building) {

        guard CLLocationCoordinate2DIsValid(building.coordinate) else { return nil }
        id = building.id
        name = building.name
        feedImage = building.feedImage
        coordinate = building.coordinate
        point = MKMapPoint(building.coordinate)
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
            && lhs.name == rhs.name
            && lhs.feedImage == rhs.feedImage
            && lhs.coordinate.latitude == rhs.coordinate.latitude
            && lhs.coordinate.longitude == rhs.coordinate.longitude
    }
}
