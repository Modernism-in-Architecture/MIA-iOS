import Foundation
import MIACore
import XCTest

final class BuildingMappingTests: XCTestCase {

    func testDecodesAndMapsBuildingList() throws {

        let response = try JSONDecoder().decode(APIBuildings.self, from: fixture("buildings"))
        let buildings = BuildingsMapper().map(response)
        XCTAssertEqual(buildings.count, 1)
        let building = try XCTUnwrap(buildings.first)
        XCTAssertEqual(building.id, 42)
        XCTAssertEqual(building.name, "Fixture House")
        XCTAssertEqual(building.coordinate.latitude, 51.84)
        XCTAssertEqual(building.coordinate.longitude, 12.23)
    }

    func testDecodesAndMapsOptionalAndEmptyDetailFields() throws {

        let response = try JSONDecoder().decode(APIBuildingDetail.self, from: fixture("building-detail"))
        let detail = BuildingsMapper().map(response)
        XCTAssertEqual(detail.id, 42)
        XCTAssertEqual(detail.name, "Fixture House")
        XCTAssertEqual(detail.cityCountry, "Germany")
        XCTAssertEqual(detail.address, "")
        XCTAssertNil(detail.feedImageURL)
        XCTAssertEqual(detail.galleryImages.count, 1)
        XCTAssertTrue(detail.architects.isEmpty)
    }

    func testDecodesAndMapsEmptyBuildingList() throws {

        let data = Data(#"{"data":[]}"#.utf8)
        let response = try JSONDecoder().decode(APIBuildings.self, from: data)
        XCTAssertTrue(BuildingsMapper().map(response).isEmpty)
    }

    private func fixture(_ name: String) throws -> Data {

        let bundle = Bundle(for: BuildingMappingTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }
}
