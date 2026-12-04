#if DEBUG
import Foundation

enum TestLaunch {

    static let isUITesting = ProcessInfo.processInfo.arguments.contains("--mia-ui-testing")

    static let isUnitTestHost = !isUITesting && (
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || ProcessInfo.processInfo.environment["XCTestSessionIdentifier"] != nil
    )

    static let usesIsolatedServices = isUITesting || isUnitTestHost
}
#endif
