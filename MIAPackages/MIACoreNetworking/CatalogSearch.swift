import Foundation
import MIACore

public enum CatalogSearch {

    public enum Availability: Equatable, Sendable {

        case loading
        case loaded
        case failed
    }

    public struct ArchitectCounts: Equatable, Sendable {

        public let buildings: Int
        public let cities: Int
        public let countries: Int
    }

    public struct Result: Sendable {

        public let buildings: [Building]
        public let architects: [Architect]
        public let architectCounts: [Int: ArchitectCounts]
        public let buildingAvailability: Availability
        public let architectAvailability: Availability
        public let isQueryEmpty: Bool
        public let prefersArchitectsFirst: Bool

        public var isComplete: Bool {
            buildingAvailability == .loaded && architectAvailability == .loaded
        }
    }

    public static func search(
        _ query: String,
        buildings: LoadingState<[Building]>,
        architects: LoadingState<[Architect]>
    ) -> Result {

        let term = normalized(query)
        let buildingAvailability = buildings.catalogAvailability
        let architectAvailability = architects.catalogAvailability
        guard !term.isEmpty else {

            return Result(
                buildings: [],
                architects: [],
                architectCounts: [:],
                buildingAvailability: buildingAvailability,
                architectAvailability: architectAvailability,
                isQueryEmpty: true,
                prefersArchitectsFirst: false
            )
        }

        let buildingItems = buildings.catalogValue ?? []
        let architectItems = architects.catalogValue ?? []
        let directArchitectIDs = Set(architectItems.filter { architect in

            let givenNameFirst = [architect.firstName, architect.lastName].joined(separator: " ")
            return normalized(givenNameFirst).contains(term) || normalized(architect.fullName).contains(term)
        }.map(\.id))

        var locationMatchIDs = Set<Int>()
        var directBuildingIDs = Set<Int>()
        for building in buildingItems {

            if normalized(building.city).contains(term) || normalized(building.country).contains(term) {

                locationMatchIDs.insert(building.id)
                directBuildingIDs.insert(building.id)
            } else if normalized(building.name).contains(term) {
                directBuildingIDs.insert(building.id)
            }
        }

        var associatedBuildingIDs = Set<Int>()
        var associatedArchitectIDs = Set<Int>()
        for building in buildingItems {

            if !directArchitectIDs.isDisjoint(with: building.architectIDs) {
                associatedBuildingIDs.insert(building.id)
            }
            if locationMatchIDs.contains(building.id) {
                associatedArchitectIDs.formUnion(building.architectIDs)
            }
        }

        let architectHits = orderedHits(architectItems, direct: directArchitectIDs, associated: associatedArchitectIDs)
        let counts = catalogCounts(for: architectHits, in: buildings)

        return Result(
            buildings: orderedHits(buildingItems, direct: directBuildingIDs, associated: associatedBuildingIDs),
            architects: architectHits,
            architectCounts: counts,
            buildingAvailability: buildingAvailability,
            architectAvailability: architectAvailability,
            isQueryEmpty: false,
            prefersArchitectsFirst: !directArchitectIDs.isEmpty
        )
    }

    private struct City: Hashable {

        let name: String
        let country: String
    }

    private struct Associations {

        var buildingIDs = Set<Int>()
        var cities = Set<City>()
        var countries = Set<String>()
    }

    public static func catalogCounts(
        for architects: [Architect],
        in catalog: LoadingState<[Building]>
    ) -> [Int: ArchitectCounts] {

        guard !architects.isEmpty, case .success(let buildings) = catalog else { return [:] }

        let hitIDs = Set(architects.map(\.id))
        var associations: [Int: Associations] = [:]
        for building in buildings {

            let participants = hitIDs.intersection(building.architectIDs)
            guard !participants.isEmpty else { continue }

            let country = normalized(building.country)
            let city = normalized(building.city)
            for id in participants {

                guard associations[id, default: Associations()].buildingIDs.insert(building.id).inserted else {
                    continue
                }
                guard !country.isEmpty else { continue }
                associations[id, default: Associations()].countries.insert(country)
                if !city.isEmpty {
                    associations[id, default: Associations()].cities.insert(City(name: city, country: country))
                }
            }
        }

        var counts: [Int: ArchitectCounts] = [:]
        for id in hitIDs {

            let places = associations[id] ?? Associations()
            counts[id] = ArchitectCounts(
                buildings: places.buildingIDs.count,
                cities: places.cities.count,
                countries: places.countries.count
            )
        }
        return counts
    }

    private static func orderedHits<Item: Identifiable>(
        _ items: [Item],
        direct: Set<Item.ID>,
        associated: Set<Item.ID>
    ) -> [Item] {

        var seenIDs = Set<Item.ID>()
        var directHits: [Item] = []
        var associatedHits: [Item] = []
        for item in items where seenIDs.insert(item.id).inserted {

            if direct.contains(item.id) {
                directHits.append(item)
            } else if associated.contains(item.id) {
                associatedHits.append(item)
            }
        }
        return directHits + associatedHits
    }

    private static func normalized(_ text: String) -> String {

        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}

private extension LoadingState {

    var catalogAvailability: CatalogSearch.Availability {

        switch self {

        case .loading: .loading

        case .success: .loaded

        case .error: .failed
        }
    }

    var catalogValue: Value? {

        guard case .success(let value) = self else { return nil }
        return value
    }
}
