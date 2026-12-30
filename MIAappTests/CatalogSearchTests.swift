import MapKit
import MIACore
import MIACoreNetworking
import Testing
@testable import MIA

struct CatalogSearchTests {

    @Test
    func flagsRequireAnExactKnownCountryName() {

        #expect(CatalogCountryFlag.flag(for: "  gERMANY ") == "🇩🇪")
        #expect(CatalogCountryFlag.flag(for: "United   Kingdom") == "🇬🇧")
        #expect(CatalogCountryFlag.flag(for: "USA") == "🇺🇸")
        #expect(CatalogCountryFlag.flag(for: "Bosnia and Herzegovina") == "🇧🇦")
        for country in ["", "  ", "Congo", "German", "West Germany", "DE", "Unknown"] {
            #expect(CatalogCountryFlag.flag(for: country) == nil)
        }
    }

    @Test
    func matchesBuildingNameWithCaseAndDiacriticFolding() {

        let result = CatalogSearch.search(
            "  GLÁSPALEIS   SCHUNCK ",
            buildings: .success([building(41, name: "Glaspaleis Schunck", architectIDs: [12])]),
            architects: .success([architect(12)])
        )

        #expect(result.buildings.map(\.id) == [41])
        #expect(result.architects.isEmpty)
    }

    @Test(arguments: ["Dessau", "Germany"])
    func matchesLocationsAndTheirArchitects(_ query: String) {

        let result = CatalogSearch.search(
            query,
            buildings: .success([
                building(42, city: "Dessau", country: "Germany", architectIDs: [12, 8, 999]),
                building(41, city: "Dessau", country: "Germany", architectIDs: [12]),
                building(42, city: "Dessau", country: "Germany")
            ]),
            architects: .success([architect(8), architect(12), architect(12), architect(13)])
        )

        #expect(result.buildings.map(\.id) == [42, 41])
        #expect(result.architects.map(\.id) == [8, 12])
        #expect(result.prefersArchitectsFirst == false)
    }

    @Test
    func matchesFullNamesAndRanksDirectBuildingsBeforeAssociatedBuildings() {

        let result = CatalogSearch.search(
            "walter Gropius",
            buildings: .success([
                building(42, architectIDs: [12, 12]),
                building(43, architectIDs: [12]),
                building(41, name: "Walter Gropius Archive", architectIDs: [12]),
                building(41, architectIDs: [12]),
                building(44)
            ]),
            architects: .success([
                Architect(id: 12, lastName: "Gropius", firstName: "Walter", fullName: "Gropius, Walter")
            ])
        )

        #expect(result.buildings.map(\.id) == [41, 42, 43])
        #expect(result.architects.map(\.id) == [12])
        #expect(result.prefersArchitectsFirst)
    }

    @Test
    func ranksDirectArchitectsBeforeAssociatedArchitects() {

        let result = CatalogSearch.search(
            "Dessau",
            buildings: .success([building(42, city: "Dessau", architectIDs: [12, 8])]),
            architects: .success([
                architect(8),
                Architect(id: 12, lastName: "Dessau", firstName: "Jane", fullName: "Dessau, Jane")
            ])
        )

        #expect(result.architects.map(\.id) == [12, 8])
        #expect(result.prefersArchitectsFirst)
    }

    @Test(arguments: ["", " \t\n "])
    func emptyQueryProducesNoHits(_ query: String) {

        let result = CatalogSearch.search(
            query,
            buildings: .success([building(42)]),
            architects: .success([architect(12)])
        )

        #expect(result.isQueryEmpty)
        #expect(result.buildings.isEmpty)
        #expect(result.architects.isEmpty)
    }

    @Test
    func keepsBuildingHitsWhileArchitectsLoad() {

        let result = CatalogSearch.search(
            "Dessau",
            buildings: .success([building(42, city: "Dessau", architectIDs: [12])]),
            architects: .loading
        )

        #expect(result.buildings.map(\.id) == [42])
        #expect(result.architects.isEmpty)
        #expect(result.buildingAvailability == .loaded)
        #expect(result.architectAvailability == .loading)
        #expect(result.isComplete == false)
    }

    @Test
    func keepsArchitectHitsWhenBuildingLoadingFails() {

        let result = CatalogSearch.search("Example", buildings: .error(.network), architects: .success([architect(12)]))

        #expect(result.buildings.isEmpty)
        #expect(result.architects.map(\.id) == [12])
        #expect(result.buildingAvailability == .failed)
        #expect(result.architectAvailability == .loaded)
        #expect(result.isComplete == false)
    }

    @Test
    func distinguishesCompleteAndIncompleteQueriesWithoutHits() {

        let complete = CatalogSearch.search("Dessau", buildings: .success([]), architects: .success([]))
        let incomplete = CatalogSearch.search("Dessau", buildings: .success([]), architects: .error(.network))

        #expect(complete.isQueryEmpty == false)
        #expect(complete.buildings.isEmpty)
        #expect(complete.architects.isEmpty)
        #expect(complete.isComplete)
        #expect(incomplete.buildings.isEmpty)
        #expect(incomplete.architects.isEmpty)
        #expect(incomplete.isComplete == false)
    }

    private func building(
        _ id: Int,
        name: String = "Catalog House",
        city: String = "",
        country: String = "",
        architectIDs: [Int] = []
    ) -> Building {

        Building(
            id: id,
            name: name,
            yearOfConstruction: "1925",
            city: city,
            country: country,
            feedImage: nil,
            previewImage: nil,
            coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0),
            architectIDs: architectIDs
        )
    }

    private func architect(_ id: Int) -> Architect {
        Architect(id: id, lastName: "Example", firstName: "Architect", fullName: "Example, Architect")
    }
}
