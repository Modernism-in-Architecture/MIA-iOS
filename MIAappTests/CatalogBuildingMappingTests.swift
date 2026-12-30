import Foundation
import MIACore
import Testing

struct CatalogBuildingMappingTests {

    @Test
    func mapsStableArchitectIDsAndKeepsBuildingsWithNullAssociations() throws {

        let buildings = try mappedBuildings(from: "catalog-buildings")
        #expect(buildings.map(\.id) == [71, 72, 73])

        let bauhaus = try #require(buildings.first)
        #expect(bauhaus.architectIDs == [12, 8])
        #expect(bauhaus.name == "Bauhaus Building")
        #expect(bauhaus.previewImage?.lastPathComponent == "bauhaus-preview.png")

        let catalogHouse = try #require(buildings.first { $0.id == 72 })
        #expect(catalogHouse.architectIDs.isEmpty)
        #expect(catalogHouse.name == "Catalog House")
        #expect(catalogHouse.city == "Berlin")
        #expect(catalogHouse.coordinate.latitude == 52.52)
        #expect(catalogHouse.feedImage?.lastPathComponent == "house-feed.png")
    }

    @Test
    func keepsBuildingsWithNullOrMissingPreviewImages() throws {

        let buildings = try mappedBuildings(from: "catalog-buildings")
        #expect(buildings.filter { $0.previewImage == nil }.map(\.id) == [72, 73])

        let library = try #require(buildings.first { $0.id == 73 })
        #expect(library.name == "Catalog Library")
        #expect(library.city == "Berlin")
        #expect(library.feedImage?.lastPathComponent == "library-feed.png")
    }

    @Test
    func mapsOlderBuildingPayloadWithoutAssociations() throws {

        let buildings = try mappedBuildings(from: "buildings")
        let building = try #require(buildings.first)
        #expect(building.id == 42)
        #expect(building.name == "Fixture House")
        #expect(building.architectIDs.isEmpty)
    }

    @Test
    func keepsBuildingsWithMissingOrNullLocations() throws {

        let json = """
        {"data": [{
            "id": 71, "name": "House", "yearOfConstruction": "1926",
            "city": null, "latitude": 51.8, "longitude": 12.2,
            "feedImage": "https://fixture.invalid/house.png", "architects": [{"id": 12}]
        }]}
        """
        let response = try JSONDecoder().decode(APIBuildings.self, from: Data(json.utf8))
        let building = try #require(BuildingsMapper().map(response).first)
        #expect(building.city.isEmpty)
        #expect(building.country.isEmpty)
        #expect(building.architectIDs == [12])
    }

    private func mappedBuildings(from fixture: String) throws -> [Building] {

        let bundle = Bundle(for: CatalogFixtureBundleToken.self)
        let url = try #require(bundle.url(forResource: fixture, withExtension: "json"))
        let response = try JSONDecoder().decode(APIBuildings.self, from: Data(contentsOf: url))
        return BuildingsMapper().map(response)
    }
}

private final class CatalogFixtureBundleToken {}
