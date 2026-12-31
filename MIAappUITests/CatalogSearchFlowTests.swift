import XCTest

final class CatalogSearchFlowTests: XCTestCase {

    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testFindsBuildingsAndArchitectsByPlaceAndReturnsToResults() {

        let app = launch()
        let field = openSearch(in: app)
        field.typeText("Dessau")

        let building = result("catalog.search.building.42", in: app)
        let architect = result("catalog.search.architect.7", in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(architect.exists)
        XCTAssertTrue(architect.label.contains("1 building, 1 city, 1 country"), architect.label)
        attachScreenshot(of: app, named: "search-dessau")

        building.tap()
        XCTAssertTrue(app.staticTexts["building.detail.title"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "surface-building-light")
        back(from: app)

        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Dessau")
        XCTAssertTrue(architect.exists)
    }

    @MainActor
    func testFindsCatalogedBuildingsFromAnArchitectNameAndClosesToMap() {

        let app = launch()
        let mapTab = app.buttons["Map"].firstMatch
        XCTAssertTrue(mapTab.waitForExistence(timeout: timeout), app.debugDescription)
        mapTab.tap()

        let field = openSearch(in: app)
        field.typeText("Walter Gropius")

        let architect = result("catalog.search.architect.7", in: app)
        let building = result("catalog.search.building.42", in: app)
        XCTAssertTrue(architect.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(building.exists)
        XCTAssertLessThan(architect.frame.minY, building.frame.minY)
        XCTAssertTrue(architect.label.contains("1 building, 1 city, 1 country"), architect.label)
        let originalPosition = architect.frame.minY
        attachScreenshot(of: app, named: "search-walter-gropius")

        architect.tap()
        let detail = app.scrollViews.staticTexts["Gropius, Walter"]
        XCTAssertTrue(detail.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(app.scrollViews.staticTexts["BUILDINGS"].exists)
        attachScreenshot(of: app, named: "surface-architect-light")
        back(from: app)

        XCTAssertTrue(architect.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, "Walter Gropius")
        XCTAssertEqual(architect.frame.minY, originalPosition, accuracy: 1)
        XCTAssertTrue(architect.label.contains("1 building, 1 city, 1 country"), architect.label)
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: timeout), app.debugDescription)
        close.tap()
        XCTAssertTrue(mapTab.waitForExistence(timeout: timeout))
        let mapLogo = app.descendants(matching: .any)["map.header.logo"]
        XCTAssertTrue(mapLogo.waitForExistence(timeout: timeout), app.debugDescription)
    }

    @MainActor
    func testArchitectCardsFollowHomeSettingsAcrossRelaunches() {

        let app = XCUIApplication()
        app.launchArguments = [
            "--mia-ui-testing", "--mia-test-related-buildings", "--mia-compare-flags",
            "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"
        ]
        app.launchEnvironment = [
            "MIA_TEST_HOME_CARD_DEFAULTS_SUITE": UUID().uuidString,
            "MIA_TEST_FAVORITE_IDS": "42"
        ]
        app.launch()
        let modes = [
            ("Photo Focus", "textOnPhoto"),
            ("Photo Focus Wide", "photoFocusWide"),
            ("Image & Text", "classic"),
            ("Glass Caption", "glassCaption")
        ]
        for (setting, mode) in modes {

            let settings = app.buttons["home.settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: timeout))
            settings.tap()
            let option = app.buttons[setting]
            XCTAssertTrue(option.waitForExistence(timeout: timeout), app.debugDescription)
            option.tap()
            app.buttons["home.settings.done"].tap()

            let location = app.staticTexts["buildings.location.\(mode).42"]
            XCTAssertTrue(location.waitForExistence(timeout: timeout))
            attachScreenshot(of: app, named: "home-\(mode)")
            let architect = result("catalog.search.architect.7", in: app)
            openSearch(in: app).typeText("Walter Gropius")
            XCTAssertTrue(architect.waitForExistence(timeout: timeout))
            architect.tap()

            let cards = app.scrollViews.buttons.matching(
                identifier: "Museum of Modern Architecture, Bajina Bašta (Бајина Башта), Serbia"
            )
            let favorite = cards.firstMatch
            XCTAssertTrue(favorite.waitForExistence(timeout: timeout), app.debugDescription)
            XCTAssertEqual(cards.count, 1)
            XCTAssertEqual(favorite.value as? String, "Favorite")
            XCTAssertTrue(app.scrollViews.staticTexts["buildings.location.\(mode).42"].exists)
            let other = app.scrollViews.buttons["Fixture Library, Berlin, Germany"]
            XCTAssertTrue(other.exists)
            XCTAssertNotEqual(other.value as? String, "Favorite")
            attachScreenshot(of: app, named: "architect-\(mode)")
            favorite.tap()
            let title = app.staticTexts["building.detail.title"]
            XCTAssertTrue(title.waitForExistence(timeout: timeout))
            XCTAssertEqual(title.label, "Museum of Modern Architecture")
            back(from: app)
            XCTAssertTrue(favorite.waitForExistence(timeout: timeout))
            app.terminate()
            app.launch()
            XCTAssertTrue(location.waitForExistence(timeout: timeout))
            openSearch(in: app).typeText("Walter Gropius")
            XCTAssertTrue(architect.waitForExistence(timeout: timeout))
            architect.tap()
            XCTAssertTrue(app.scrollViews.staticTexts["buildings.location.\(mode).42"].waitForExistence(timeout: timeout))
            app.terminate()
            app.launch()
        }
    }

    @MainActor
    func testCatalogAndDetailsRemainAccessibleInDarkAppearance() {

        let app = launch(additionalArguments: ["-appAppearance", "dark"])
        openSearch(in: app).typeText("Dessau")
        let building = result("catalog.search.building.42", in: app)
        let architect = result("catalog.search.architect.7", in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(architect.exists)
        attachScreenshot(of: app, named: "surface-search-dark")

        building.tap()
        XCTAssertTrue(app.staticTexts["building.detail.title"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "surface-building-dark")
        back(from: app)

        XCTAssertTrue(architect.waitForExistence(timeout: timeout), app.debugDescription)
        architect.tap()
        XCTAssertTrue(app.scrollViews.staticTexts["Gropius, Walter"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "surface-architect-dark")
    }

    @MainActor
    func testSearchConveysEmptyAndUnavailableCatalogStates() {

        let app = launch(additionalArguments: ["--mia-fail-first-buildings"])
        XCTAssertTrue(app.staticTexts["Network Error"].waitForExistence(timeout: timeout))
        let field = openSearch(in: app)
        XCTAssertTrue(app.staticTexts["Search the catalog"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "surface-search-empty-query")

        field.typeText("zzzz")
        let retry = app.buttons["Retry loading buildings"]
        XCTAssertTrue(retry.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "surface-search-retry")
        retry.tap()
        let noResults = app.descendants(matching: .any)["catalog.search.no-results"].firstMatch
        XCTAssertTrue(noResults.waitForExistence(timeout: timeout), app.debugDescription)
        attachScreenshot(of: app, named: "surface-search-no-results")
    }

    @MainActor
    func testArchitectCountsAppearAfterRetryingBuildingList() {

        let app = launch(additionalArguments: ["--mia-fail-first-buildings"])
        XCTAssertTrue(app.staticTexts["Network Error"].waitForExistence(timeout: timeout))
        openSearch(in: app).typeText("Walter Gropius")
        let architect = result("catalog.search.architect.7", in: app)
        XCTAssertTrue(architect.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(architect.isHittable)
        XCTAssertEqual(architect.label, "Gropius, Walter")
        app.buttons["Retry loading buildings"].tap()
        XCTAssertTrue(result("catalog.search.building.42", in: app).waitForExistence(timeout: timeout))
        XCTAssertTrue(architect.label.contains("1 building, 1 city, 1 country"), architect.label)
    }

    @MainActor
    func testArchitectCountsWrapAtAccessibilityTextSize() {

        let app = launch(additionalArguments: [
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityM"
        ])
        openSearch(in: app).typeText("Walter Gropius")
        let architect = result("catalog.search.architect.7", in: app)
        XCTAssertTrue(architect.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(architect.label.contains("Gropius, Walter"))
        XCTAssertTrue(architect.label.contains("1 building, 1 city, 1 country"), architect.label)
        XCTAssertGreaterThan(architect.frame.height, 100)
        attachScreenshot(of: app, named: "search-architect-large-text")
    }

    @MainActor
    func testBuildingResultsRemainVisibleAcrossThumbnailStates() {

        let app = launch(additionalArguments: ["--mia-test-catalog-thumbnails"])
        openSearch(in: app).typeText("Dessau")

        let loaded = result("catalog.search.building.42", in: app)
        let missing = result("catalog.search.building.43", in: app)
        let unavailable = result("catalog.search.building.44", in: app)
        XCTAssertTrue(loaded.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(missing.exists)
        XCTAssertTrue(unavailable.exists)
        XCTAssertTrue(loaded.label.contains("Fixture House"))
        XCTAssertTrue(missing.label.contains("Museum of Modern Architecture"))
        XCTAssertTrue(unavailable.label.contains("Fixture Library"))
        XCTAssertLessThan(loaded.frame.minY, missing.frame.minY)
        XCTAssertLessThan(missing.frame.minY, unavailable.frame.minY)
        attachScreenshot(of: app, named: "search-building-thumbnails")
    }

    @MainActor
    func testLongBuildingResultWrapsAtAccessibilityTextSize() {

        let app = launch(additionalArguments: [
            "--mia-test-catalog-thumbnails",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityM"
        ])
        openSearch(in: app).typeText("Museum")

        let building = result("catalog.search.building.43", in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(building.label.contains("Museum of Modern Architecture"))
        XCTAssertTrue(building.label.contains("Dessau"))
        XCTAssertGreaterThan(building.frame.height, 80)
        attachScreenshot(of: app, named: "search-building-thumbnails-large-text")
    }

    @MainActor
    func testCountryFlagsPersistAndKeepLongResultsAccessible() {

        let app = XCUIApplication()
        app.launchArguments = [
            "--mia-ui-testing", "--mia-compare-flags", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"
        ]
        app.launchEnvironment["MIA_TEST_HOME_CARD_DEFAULTS_SUITE"] = UUID().uuidString
        for expected in ["0", "1", "0"] {

            app.launch()
            let settings = app.buttons["home.settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: timeout))
            settings.tap()
            let toggle = app.switches["catalog.search.countryFlags"]
            XCTAssertTrue(toggle.waitForExistence(timeout: timeout))
            XCTAssertEqual(toggle.value as? String, expected)
            if expected == "1" {
                attachScreenshot(of: app, named: "settings-country-flags")
            }
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
            XCTAssertEqual(toggle.value as? String, expected == "0" ? "1" : "0")
            app.buttons["home.settings.done"].tap()

            openSearch(in: app).typeText("Bajina")
            let building = result("catalog.search.building.42", in: app)
            XCTAssertTrue(building.waitForExistence(timeout: timeout))
            XCTAssertTrue(building.label.contains("Bajina Bašta (Бајина Башта), Serbia"), building.label)
            if expected == "1" {
                attachScreenshot(of: app, named: "flags-off")
            } else {
                attachScreenshot(of: app, named: "flags-on")
            }
            building.tap()
            XCTAssertTrue(app.staticTexts["building.detail.title"].waitForExistence(timeout: timeout))
            app.terminate()
        }
    }

    @MainActor
    private func launch(additionalArguments: [String] = []) -> XCUIApplication {

        let app = XCUIApplication()
        app.launchArguments = ["--mia-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            + additionalArguments
        app.launch()
        return app
    }

    @MainActor
    private func openSearch(in app: XCUIApplication) -> XCUIElement {

        XCTAssertFalse(app.searchFields.firstMatch.exists, app.debugDescription)
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: timeout), app.debugDescription)
        search.tap()

        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: timeout), app.debugDescription)
        let keyboardIntroduction = app.buttons["Continue"].firstMatch
        if keyboardIntroduction.exists {
            keyboardIntroduction.tap()
        }
        return field
    }

    @MainActor
    private func result(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func back(from app: XCUIApplication) {

        let leadingEdge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.35))
        let trailingPoint = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.35))
        leadingEdge.press(forDuration: 0.05, thenDragTo: trailingPoint)
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
