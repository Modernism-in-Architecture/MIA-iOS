import Foundation
import MIACore

public enum CatalogSearch {

    public enum Availability: Equatable, Sendable {

        case loading
        case loaded
        case failed
    }

    public struct Result: Sendable {

        public let buildings: [Building]
        public let architects: [Architect]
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

        return Result(
            buildings: orderedHits(buildingItems, direct: directBuildingIDs, associated: associatedBuildingIDs),
            architects: orderedHits(architectItems, direct: directArchitectIDs, associated: associatedArchitectIDs),
            buildingAvailability: buildingAvailability,
            architectAvailability: architectAvailability,
            isQueryEmpty: false,
            prefersArchitectsFirst: !directArchitectIDs.isEmpty
        )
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
