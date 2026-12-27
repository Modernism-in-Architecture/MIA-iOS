import MapKit
import MIACore
import XCTest
@testable import MIA

final class MapPinDisplayTests: XCTestCase {

    @MainActor
    func testViewportIncludesHalfAScreenOfPaddingOnEachSide() {

        let display = MapPinDisplay(
            rect: MKMapRect(x: 100, y: 200, width: 100, height: 200),
            distance: 1_000
        )
        XCTAssertTrue(display.includes(MKMapPoint(x: 150, y: 300)))
        XCTAssertTrue(display.includes(MKMapPoint(x: 50, y: 100)))
        XCTAssertTrue(display.includes(MKMapPoint(x: 250, y: 500)))
        XCTAssertFalse(display.includes(MKMapPoint(x: 49, y: 300)))
        XCTAssertFalse(display.includes(MKMapPoint(x: 150, y: 501)))
    }

    @MainActor
    func testViewportWrapsAtDateLine() {

        let display = MapPinDisplay(
            rect: MKMapRect(x: 0, y: 200, width: 100, height: 200),
            distance: 1_000
        )
        XCTAssertTrue(display.includes(MKMapPoint(x: MKMapRect.world.width - 25, y: 300)))
    }

    func testPinShadowChangesAtFiveKilometersInEitherDirection() {

        for distance in [4_999.0, 5_000, 20_000, 5_000, 4_999] {

            let display = MapPinDisplay(rect: .world, distance: distance)
            XCTAssertEqual(display.showsShadow, distance < 5_000)
        }
    }

    func testCatalogRefreshReplacesPinsWithSameIDAndClearsEmptyArea() {

        let display = MapPinDisplay(rect: testRect, distance: 1_000)
        let initial = display.visibleBuildings(in: makeBuildings([100]))
        let moved = display.visibleBuildings(in: makeBuildings([150]))
        XCTAssertEqual(initial.map(\.id), [0])
        XCTAssertEqual(moved.map(\.id), [0])
        XCTAssertNotEqual(initial, moved)
        XCTAssertTrue(display.visibleBuildings(in: makeBuildings([900])).isEmpty)
        XCTAssertTrue(display.visibleBuildings(in: []).isEmpty)
    }

    private let testRect = MKMapRect(x: 140_000_000, y: 90_000_000, width: 400, height: 400)

    private func makeBuildings(_ offsets: [Int]) -> [MapBuilding] {

        offsets.enumerated().map { index, x in

            Building(
                id: index,
                name: String(x),
                yearOfConstruction: "",
                city: "",
                country: "",
                feedImage: nil,
                previewImage: nil,
                coordinate: MKMapPoint(x: testRect.minX + Double(x), y: testRect.midY).coordinate
            )
        }.compactMap(MapBuilding.init)
    }
}
