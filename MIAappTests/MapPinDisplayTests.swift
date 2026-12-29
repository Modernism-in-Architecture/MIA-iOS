import MapKit
import MIACore
import SwiftUI
import XCTest
@testable import MIA

final class MapPinDisplayTests: XCTestCase {

    @MainActor
    func testLeipzigFallbackCamera() throws {

        let camera = try XCTUnwrap(MapCameraPosition.leipzig.camera)
        XCTAssertEqual(camera.centerCoordinate.latitude, 51.378277, accuracy: 0.000001)
        XCTAssertEqual(camera.centerCoordinate.longitude, 12.362067, accuracy: 0.000001)
        XCTAssertEqual(camera.distance, 1_000, accuracy: 0.01)
    }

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

    @MainActor
    func testClusterSizesGrowAndStayBounded() {

        let sizes = (2...663).map { MapClusterBadge.diameter(for: $0) }
        XCTAssertEqual(sizes, sizes.sorted())
        XCTAssertEqual(MapClusterBadge.diameter(for: 3), 28)
        XCTAssertEqual(MapClusterBadge.diameter(for: 73), 51)
        XCTAssertEqual(sizes.last, 56)
    }

    @MainActor
    func testGrowingClustersMergeAndRetainWeightedCenter() {

        let display = MapPinDisplay(rect: testRect, distance: 80_000)
        let buildings = makeBuildings(Array(repeating: 100, count: 73) + Array(repeating: 147, count: 30))
        let groups = display.pins(for: buildings, width: 400)
        XCTAssertEqual(groups.map(\.count), [103])
        XCTAssertEqual(groups.first?.center.x ?? 0, testRect.minX + 100 + 47 * 30.0 / 103, accuracy: 0.001)
    }

    @MainActor
    func testProjectionRechecksMergedCenterAgainstEarlierNeighbors() {

        let display = MapPinDisplay(rect: testRect, distance: 80_000)
        let buildings = makeBuildings([60, 60, 160, 160, 260, 260])
        let groups = display.pins(for: buildings, width: 400) { coordinate in

            let x = MKMapPoint(coordinate).x - self.testRect.minX
            if x < 100 { return .zero }
            return CGPoint(x: 33, y: (x - 210) * 0.34)
        }
        XCTAssertEqual(groups.map(\.count), [6])
    }

    @MainActor
    func testClosestZoomStepNeverClustersCoincidentBuildings() {

        let buildings = makeBuildings([100, 100, 101])
        for distance in [1_000.0, 1_050, 1_500, 2_000] {

            let display = MapPinDisplay(rect: testRect, distance: distance)
            let pins = display.pins(for: buildings, width: 400)
            XCTAssertEqual(pins.map(\.count), [1, 1, 1])
        }
    }

    @MainActor
    func testClustersSpanCellEdgesAndSplitAtMinimumDistance() {

        let buildings = makeBuildings([79, 81, 220, 900])
        let far = MapPinDisplay(rect: testRect, distance: 2_001)
        let near = MapPinDisplay(rect: testRect, distance: 1_000)
        let groups = far.pins(for: buildings, width: 400)
        XCTAssertEqual(groups.map(\.count), [2, 1])
        XCTAssertEqual(groups.map(\.id), ["map.cluster.0", "map.pin.2"])
        XCTAssertEqual(near.pins(for: buildings, width: 400).count, 3)
    }

    @MainActor
    func testGroupsKeepFourPointsBetweenTheirOuterEdges() {

        let display = MapPinDisplay(rect: testRect, distance: 10_000)
        let buildings = makeBuildings([0, 0, 80, 80])
        for spacing in [35.9, 36.0] {

            let groups = display.pins(for: buildings, width: 400) { coordinate in

                let x = MKMapPoint(coordinate).x - self.testRect.minX
                return CGPoint(x: x < 40 ? 0 : spacing, y: 0)
            }
            XCTAssertEqual(groups.map(\.count), spacing < 36 ? [4] : [2, 2])
        }
    }
}
