import SwiftUI

enum AppAppearance: String, CaseIterable {

    case system
    case light
    case dark

    static let storageKey = "appAppearance"

    var title: LocalizedStringKey {

        switch self {

        case .system:
            "System"

        case .light:
            "Light"

        case .dark:
            "Dark"
        }
    }

    static var settingsStore: UserDefaults? {

        #if DEBUG
        if TestLaunch.isUITesting,
           let suiteName = ProcessInfo.processInfo.environment["MIA_TEST_HOME_CARD_DEFAULTS_SUITE"] {
            return UserDefaults(suiteName: suiteName)
        }
        #endif

        return nil
    }

    var colorScheme: ColorScheme? {

        switch self {

        case .system:
            nil

        case .light:
            .light

        case .dark:
            .dark
        }
    }
}
