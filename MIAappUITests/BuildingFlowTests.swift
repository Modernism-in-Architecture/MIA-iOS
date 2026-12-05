import XCTest

final class BuildingFlowTests: XCTestCase {

    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testOpensBuildingAndSwitchesTabs() {

        let app = launch()
        let building = app.staticTexts["buildings.row.42"]
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        XCTAssertEqual(building.label, "Fixture House")
        building.tap()

        let detail = app.staticTexts["building.detail.title"]
        XCTAssertTrue(detail.waitForExistence(timeout: timeout))
        XCTAssertEqual(detail.label, "Fixture House")

        let leadingEdge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        let trailingPoint = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        leadingEdge.press(forDuration: 0.05, thenDragTo: trailingPoint)
        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)

        // SwiftUI can present the tabs in a sidebar instead of a tab bar.
        let bookmarksTab = app.buttons.matching(NSPredicate(format: "label == %@", "Bookmarks")).firstMatch
        XCTAssertTrue(bookmarksTab.waitForExistence(timeout: timeout), app.debugDescription)
        bookmarksTab.tap()
        XCTAssertTrue(app.navigationBars["Bookmarks"].waitForExistence(timeout: timeout))

        let buildingsTab = app.buttons.matching(NSPredicate(format: "label == %@", "Buildings")).firstMatch
        XCTAssertTrue(buildingsTab.waitForExistence(timeout: timeout), app.debugDescription)
        buildingsTab.tap()
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
    }

    @MainActor
    func testPullToRefreshRecoversFromInitialBuildingsError() {

        let app = launch(failFirstRequest: true)
        let error = app.staticTexts["Network Error"]
        XCTAssertTrue(error.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(app.staticTexts["The server is not reachable.\nPlease try again later!"].exists)

        let building = app.staticTexts["buildings.row.42"]
        XCTAssertFalse(building.exists)
        attachScreenshot(of: app, named: "buildings-error")

        let errorList = app.descendants(matching: .any)["buildings.error.list"]
        XCTAssertTrue(errorList.exists, app.debugDescription)
        let start = errorList.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        let end = errorList.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        start.press(forDuration: 0.05, thenDragTo: end)

        XCTAssertTrue(building.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(building.label, "Fixture House")
        XCTAssertFalse(error.exists)
        attachScreenshot(of: app, named: "buildings-recovered")
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func launch(failFirstRequest: Bool = false) -> XCUIApplication {

        let app = XCUIApplication()
        app.launchArguments = ["--mia-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if failFirstRequest {
            app.launchArguments.append("--mia-fail-first-buildings")
        }
        app.launch()
        return app
    }
}
