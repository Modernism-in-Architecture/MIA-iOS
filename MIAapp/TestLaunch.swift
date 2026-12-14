#if DEBUG
import Foundation

enum TestLaunch {

    static let isUITesting = ProcessInfo.processInfo.arguments.contains("--mia-ui-testing")

    static let isUnitTestHost = !isUITesting && (
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || ProcessInfo.processInfo.environment["XCTestSessionIdentifier"] != nil
    )

    static let usesIsolatedServices = isUITesting || isUnitTestHost

    static var buildingURL: URL? {

        guard isUITesting,
              let value = ProcessInfo.processInfo.environment["MIA_TEST_BUILDING_URL"] else { return nil }

        return URL(string: value)
    }

    static var favoritesState: BookmarksViewModel.State {

        switch ProcessInfo.processInfo.environment["MIA_TEST_FAVORITES_STATE"] {

        case "loading":
            return .loading

        case "unavailable":
            return .unavailable

        default:
            return .loaded
        }
    }

    static var favoriteIDs: [Int] {

        let value = ProcessInfo.processInfo.environment["MIA_TEST_FAVORITE_IDS"] ?? ""
        return value.split(separator: ",").compactMap { Int($0) }
    }
}
#endif
