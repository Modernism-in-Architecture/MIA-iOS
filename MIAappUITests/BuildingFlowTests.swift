import UIKit
import XCTest

final class BuildingFlowTests: XCTestCase {

    private let timeout: TimeInterval = 10

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testStartsOnHomeAndKeepsSeparateTabPaths() {

        let app = launch()
        let building = buildingRow(in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        let homeLogo = app.descendants(matching: .any)["home.header.logo"]
        let favorites = app.buttons["home.favorites.filter"]
        XCTAssertTrue(homeLogo.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(homeLogo.label, "MIA")
        XCTAssertEqual(favorites.label, "My Favorites")
        XCTAssertEqual(app.tabBars.buttons["Home"].label, "Home")
        XCTAssertFalse(app.navigationBars.staticTexts["Home"].exists)
        attachScreenshot(of: app, named: "home")

        building.tap()
        assertFixtureDetail(in: app)

        selectTab("Map", in: app)
        let mapLogo = mapHeader(in: app)
        XCTAssertTrue(mapLogo.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(mapLogo.label, "MIA")
        XCTAssertEqual(app.tabBars.buttons["Map"].label, "Map")
        if UIDevice.current.userInterfaceIdiom == .phone && app.frame.height > app.frame.width {
            XCTAssertFalse(app.navigationBars.firstMatch.exists, app.debugDescription)
        } else {
            XCTAssertFalse(app.navigationBars.staticTexts["Map"].exists)
        }
        attachScreenshot(of: app, named: "map")

        selectTab("Home", in: app)
        assertFixtureDetail(in: app)
        goBack(in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
    }

    @MainActor
    func testBuildingArchitectNavigationAndReturn() {

        let app = launch(
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: ["--mia-test-building-architects"]
        )
        assertFixtureDetail(in: app)
        let row = app.buttons["building.detail.architect.7"]
        XCTAssertTrue(row.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(row.label.contains("Gropius, Walter"))
        XCTAssertTrue(row.label.contains("1 building, 1 city, 1 country"), row.label)
        XCTAssertGreaterThanOrEqual(row.frame.height, 44)
        for _ in 0..<3 where row.frame.maxY > app.frame.maxY - 100 {
            app.swipeUp()
        }
        attachScreenshot(of: app, named: "rows-single")
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.7)).tap()
        XCTAssertTrue(app.scrollViews.staticTexts["Gropius, Walter"].waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "architect-detail")
        goBack(in: app)
        assertFixtureDetail(in: app)
        XCTAssertTrue(row.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "rows-return")
    }

    @MainActor
    func testBuildingArchitectWithoutCatalog() {

        let app = launch(
            failFirstRequest: true,
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: ["--mia-test-building-architects"]
        )
        let row = app.buttons["building.detail.architect.7"]
        XCTAssertTrue(row.waitForExistence(timeout: timeout))
        XCTAssertEqual(row.label, "Gropius, Walter")
        row.tap()
        XCTAssertTrue(app.scrollViews.staticTexts["Gropius, Walter"].waitForExistence(timeout: timeout))
    }

    @MainActor
    func testBuildingArchitectRowsAtLargeTextSize() {

        let app = launch(
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: [
                "--mia-test-multiple-architects",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"
            ]
        )
        let first = app.buttons["building.detail.architect.7"]
        let second = app.buttons["building.detail.architect.8"]
        XCTAssertTrue(first.waitForExistence(timeout: timeout))
        XCTAssertTrue(second.waitForExistence(timeout: timeout))
        XCTAssertLessThan(first.frame.maxY, second.frame.minY)
        XCTAssertTrue(second.label.contains("Schütte-Lihotzky von Hohenberg, Margarete"))
        XCTAssertTrue(second.label.contains("1 building, 1 city, 1 country"), second.label)
        for _ in 0..<4 where second.frame.maxY > app.frame.maxY - 100 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            start.press(forDuration: 0.1, thenDragTo: end)
        }
        attachScreenshot(of: app, named: "rows-large")
    }

    @MainActor
    func testBuildingLinkOpensDetailOnHome() {

        let app = launch(environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"])
        assertFixtureDetail(in: app)
        XCTAssertFalse(app.staticTexts["ARCHITECTS"].exists)

        goBack(in: app)
        XCTAssertTrue(buildingRow(in: app).waitForExistence(timeout: timeout))
    }

    @MainActor
    func testGalleryOpensSelectedOccurrenceAndReturnsToDetail() {

        let app = launch(
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: ["--mia-test-gallery"]
        )
        assertFixtureDetail(in: app)
        let thumbnail = app.buttons["building.gallery.thumbnail.2"]
        for _ in 0..<4 where !thumbnail.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(thumbnail.isHittable)
        thumbnail.tap()
        let pages = app.descendants(matching: .any)
        let selected = pages["building.gallery.page.2"]
        XCTAssertTrue(selected.waitForExistence(timeout: timeout))
        let loaded = pages.matching(NSPredicate(format: "value == %@", "100%"))
        XCTAssertTrue(loaded.firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "gallery-full-image")
        selected.swipeLeft()
        let failure = pages["building.gallery.page.3"]
        XCTAssertTrue(failure.waitForExistence(timeout: timeout))
        let error = app.descendants(matching: .any).matching(NSPredicate(format: "value == %@", "No image found"))
        XCTAssertTrue(error.firstMatch.waitForExistence(timeout: timeout))
        attachScreenshot(of: app, named: "gallery-image-error")
        app.buttons["building.gallery.close"].tap()
        XCTAssertTrue(thumbnail.wait(for: \.isHittable, toEqual: true, timeout: timeout))
        thumbnail.tap()
        XCTAssertTrue(selected.waitForExistence(timeout: timeout))
    }

    @MainActor
    func testGalleryControlsAndDownwardDismissal() {

        let app = launch(environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"])
        assertFixtureDetail(in: app)
        let thumbnail = app.buttons["building.gallery.thumbnail.0"]
        for _ in 0..<4 where !thumbnail.isHittable {
            app.swipeUp()
        }
        thumbnail.tap()
        let page = app.descendants(matching: .any)["building.gallery.page.0"]
        let close = app.buttons["building.gallery.close"]
        XCTAssertTrue(close.waitForExistence(timeout: timeout))
        page.tap()
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: false, timeout: timeout))
        page.tap()
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: timeout))
        page.doubleTap()
        XCTAssertTrue(close.isHittable)
        page.swipeDown()
        XCTAssertTrue(close.isHittable)
        page.doubleTap()
        page.swipeDown()
        XCTAssertTrue(thumbnail.wait(for: \.isHittable, toEqual: true, timeout: timeout))
    }

    @MainActor
    func testGalleryDragAndReturn() {

        let app = launch(
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: ["--mia-test-gallery"]
        )
        assertFixtureDetail(in: app)
        let thumbnail = app.buttons["building.gallery.thumbnail.0"]
        for _ in 0..<4 where !thumbnail.isHittable {
            app.swipeUp()
        }
        thumbnail.tap()
        let page = app.descendants(matching: .any)["building.gallery.page.0"]
        let close = app.buttons["building.gallery.close"]
        XCTAssertTrue(close.waitForExistence(timeout: timeout))
        let start = page.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        let short = start.withOffset(CGVector(dx: 0, dy: 90))
        start.press(forDuration: 0.1, thenDragTo: short, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(close.isHittable)
        let long = start.withOffset(CGVector(dx: 0, dy: 240))
        start.press(forDuration: 0.1, thenDragTo: long, withVelocity: .slow, thenHoldForDuration: 0.2)
        XCTAssertTrue(thumbnail.wait(for: \.isHittable, toEqual: true, timeout: timeout))
    }

    @MainActor
    func testEmptyGalleryHidesThumbnails() {

        let app = launch(
            environment: ["MIA_TEST_BUILDING_URL": "MIAApp://building/42"],
            additionalArguments: ["--mia-empty-gallery"]
        )
        assertFixtureDetail(in: app)
        app.swipeUp()
        XCTAssertFalse(app.buttons["building.gallery.thumbnail.0"].exists)
    }

    @MainActor
    func testAppearanceCanBeChangedAndPersistsAfterRelaunch() {

        let app = launch()
        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: timeout))
        settings.tap()

        let appearance = app.buttons["app.appearance"]
        XCTAssertTrue(appearance.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(appearance.value as? String, "System")

        appearance.tap()
        app.buttons["Dark"].tap()
        XCTAssertEqual(appearance.value as? String, "Dark")
        attachScreenshot(of: app, named: "surface-settings-dark")
        app.buttons["home.settings.done"].tap()
        attachScreenshot(of: app, named: "home-appearance-dark")
        chooseHomeCardSetting("Image & Text", in: app)
        attachScreenshot(of: app, named: "surface-home-classic-dark")

        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: timeout))
        settings.tap()
        XCTAssertTrue(appearance.waitForExistence(timeout: timeout))
        XCTAssertEqual(appearance.value as? String, "Dark")

        appearance.tap()
        app.buttons["Light"].tap()
        XCTAssertEqual(appearance.value as? String, "Light")
        attachScreenshot(of: app, named: "surface-settings-light")
        app.buttons["home.settings.done"].tap()
        attachScreenshot(of: app, named: "home-appearance-light")

        settings.tap()
        appearance.tap()
        app.buttons["System"].tap()
        XCTAssertEqual(appearance.value as? String, "System")
    }

    @MainActor
    func testHomeCardModeDefaultsToPhotoAndPersistsAfterRelaunch() {

        let app = launch(environment: ["MIA_TEST_FAVORITE_IDS": "42"])
        let photoLocation = app.staticTexts["buildings.location.textOnPhoto.42"]
        let classicLocation = app.staticTexts["buildings.location.classic.42"]
        let otherBuilding = app.staticTexts["buildings.row.43"]

        XCTAssertTrue(photoLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(photoLocation.label, "Dessau, Germany")
        XCTAssertFalse(classicLocation.exists)
        XCTAssertTrue(otherBuilding.exists)
        attachScreenshot(of: app, named: "home-photo-cards")

        app.buttons["home.favorites.filter"].tap()
        XCTAssertFalse(otherBuilding.exists)

        chooseHomeCardSetting("Image & Text", in: app)
        XCTAssertTrue(classicLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(classicLocation.label, "Dessau, Germany")
        XCTAssertFalse(photoLocation.exists)
        XCTAssertFalse(otherBuilding.exists)
        attachScreenshot(of: app, named: "home-classic-cards")

        app.terminate()
        app.launch()
        XCTAssertTrue(classicLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(photoLocation.exists)

        let glassLocation = app.staticTexts["buildings.location.glassCaption.42"]
        app.buttons["home.favorites.filter"].tap()
        XCTAssertFalse(otherBuilding.exists)
        chooseHomeCardSetting("Glass Caption", in: app)
        XCTAssertTrue(glassLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(otherBuilding.exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(glassLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(classicLocation.exists)

        let wideLocation = app.staticTexts["buildings.location.photoFocusWide.42"]
        chooseHomeCardSetting("Photo Focus Wide", in: app)
        XCTAssertTrue(wideLocation.waitForExistence(timeout: timeout), app.debugDescription)
        app.terminate()
        app.launch()
        XCTAssertTrue(wideLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(glassLocation.exists)

        chooseHomeCardSetting("Photo Focus", in: app)
        XCTAssertTrue(photoLocation.waitForExistence(timeout: timeout), app.debugDescription)
        app.terminate()
        app.launch()
        XCTAssertTrue(photoLocation.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertFalse(classicLocation.exists)
        buildingRow(in: app).tap()
        assertFixtureDetail(in: app)
    }

    @MainActor
    func testHomeCardAccessibilityAtMaximumTextSize() {

        let app = launch(
            environment: ["MIA_TEST_FAVORITE_IDS": "42"],
            additionalArguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        )
        XCTAssertTrue(buildingRow(in: app).waitForExistence(timeout: timeout))
        for mode in ["textOnPhoto", "photoFocusWide", "classic", "glassCaption"] {

            if mode == "photoFocusWide" {
                chooseHomeCardSetting("Photo Focus Wide", in: app)
            } else if mode == "classic" {
                chooseHomeCardSetting("Image & Text", in: app)
            } else if mode == "glassCaption" {
                chooseHomeCardSetting("Glass Caption", in: app)
            }
            let favorite = app.buttons["Fixture House, Dessau, Germany"]
            let other = app.buttons["Fixture Library, Berlin, Germany"]
            XCTAssertTrue(favorite.waitForExistence(timeout: timeout), app.debugDescription)
            XCTAssertEqual(favorite.value as? String, "Favorite")
            XCTAssertTrue(other.exists, app.debugDescription)
            XCTAssertNotEqual(other.value as? String, "Favorite")
            XCTAssertTrue(app.staticTexts["buildings.location.\(mode).42"].exists)
            attachScreenshot(of: app, named: "home-accessibility-\(mode)")
            favorite.tap()
            assertFixtureDetail(in: app)
            goBack(in: app)
        }
    }

    @MainActor
    func testHomeCardTitleTypefaceCanBeComparedOnTheSameBuilding() {

        let app = launch()
        let building = buildingRow(in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        let defaultWidth = building.frame.width
        attachScreenshot(of: app, named: "home-title-jost")

        chooseHomeCardSetting("System Font", in: app)
        XCTAssertEqual(building.label, "Fixture House")
        XCTAssertNotEqual(building.frame.width, defaultWidth, accuracy: 0.5)
        attachScreenshot(of: app, named: "home-title-system")

        chooseHomeCardSetting("NeverMind Bauhaus", in: app)
        XCTAssertEqual(building.label, "Fixture House")
        XCTAssertNotEqual(building.frame.width, defaultWidth, accuracy: 0.5)
        attachScreenshot(of: app, named: "home-title-bauhaus")

        chooseHomeCardSetting("Jost Medium", in: app)
        XCTAssertEqual(building.frame.width, defaultWidth, accuracy: 0.5)
    }

    @MainActor
    func testWrappedHomeTitleHasSpaceBeforeItsLocation() {

        let app = launch(additionalArguments: ["--mia-test-catalog-thumbnails"])
        let title = app.staticTexts["buildings.row.43"]
        let location = app.staticTexts["buildings.location.textOnPhoto.43"]
        XCTAssertTrue(buildingRow(in: app).waitForExistence(timeout: timeout))
        app.swipeUp()
        XCTAssertTrue(title.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(location.exists)
        XCTAssertGreaterThan(title.frame.height, 30)
        XCTAssertGreaterThanOrEqual(location.frame.minY - title.frame.maxY, 7)
        attachScreenshot(of: app, named: "home-wrapped-title-spacing")
    }

    @MainActor
    func testZoomedOutImagePinOpensTheSameBuilding() {

        let app = launch(additionalArguments: ["-mapTrial.useDots", "YES"])
        let pin = focusFixtureBuilding(in: app)
        XCTAssertEqual(pin.label, "Fixture House")
        attachScreenshot(of: app, named: "map-image")
        for _ in 0..<5 {
            app.maps.firstMatch.twoFingerTap()
        }
        XCTAssertTrue(pin.waitForExistence(timeout: timeout))
        XCTAssertEqual(pin.label, "Fixture House")
        attachScreenshot(of: app, named: "map-zoomed-out-image")
        pin.tap()
        assertFixtureDetail(in: app)
    }

    @MainActor
    func testFailedPinImageKeepsBuildingSelectable() {

        let app = launch(additionalArguments: ["--mia-fail-map-image"])
        let pin = focusFixtureBuilding(in: app)
        XCTAssertEqual(pin.label, "Fixture House")
        attachScreenshot(of: app, named: "map-image-error")
        pin.tap()
        assertFixtureDetail(in: app)
    }

    @MainActor
    private func focusFixtureBuilding(in app: XCUIApplication) -> XCUIElement {

        let building = buildingRow(in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        building.tap()
        assertFixtureDetail(in: app)
        let showOnMap = app.buttons["building.showOnMap"]
        for _ in 0..<4 where !showOnMap.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(showOnMap.isHittable)
        showOnMap.tap()
        XCTAssertTrue(mapHeader(in: app).waitForExistence(timeout: timeout), app.debugDescription)
        let pin = app.descendants(matching: .any).matching(identifier: "map.pin.42").firstMatch
        XCTAssertTrue(pin.waitForExistence(timeout: timeout))
        XCTAssertTrue(pin.isHittable)
        return pin
    }

    @MainActor
    func testClusterZoomRestoresIndividualPins() {
        checkClusterZoom(appearance: "Light")
    }

    @MainActor
    func testClusterZoomInDarkAppearanceWithLegacySettings() {
        checkClusterZoom(appearance: "Dark")
    }

    @MainActor
    private func checkClusterZoom(appearance: String) {

        let app = launch(additionalArguments: [
            "--mia-test-catalog-thumbnails",
            "-mapTrial.filterPins", "NO",
            "-mapTrial.clusterPins", "NO",
            "-mapTrial.logoColors", "YES"
        ])
        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: timeout))
        settings.tap()
        let picker = app.buttons["app.appearance"]
        XCTAssertTrue(picker.waitForExistence(timeout: timeout))
        picker.tap()
        app.buttons[appearance].tap()
        XCTAssertEqual(picker.value as? String, appearance)
        XCTAssertFalse(app.switches["map.clusterPins"].exists)
        XCTAssertFalse(app.buttons["map.palette.logo"].exists)
        app.buttons["home.settings.done"].tap()

        let pin = focusFixtureBuilding(in: app)
        let cluster = app.descendants(matching: .any).matching(identifier: "map.cluster.42").firstMatch
        XCTAssertFalse(cluster.exists)
        for _ in 0..<6 where !cluster.exists {
            app.maps.firstMatch.twoFingerTap()
        }
        XCTAssertTrue(cluster.waitForExistence(timeout: timeout))
        XCTAssertTrue(cluster.label.contains("buildings, zoom in"))
        attachScreenshot(of: app, named: "map-cluster-\(appearance)")
        cluster.tap()
        XCTAssertTrue(pin.waitForExistence(timeout: timeout))
        XCTAssertEqual(pin.label, "Fixture House")
        attachScreenshot(of: app, named: "map-unclustered-\(appearance)")
        let position = pin.frame
        pin.tap()
        assertFixtureDetail(in: app)
        goBack(in: app)
        XCTAssertTrue(pin.waitForExistence(timeout: timeout))
        XCTAssertEqual(pin.frame.midX, position.midX, accuracy: 20)
        XCTAssertEqual(pin.frame.midY, position.midY, accuracy: 20)
    }

    @MainActor
    func testShowOnMapFocusesBuildingAndBackPreservesPannedViewport() {

        let app = launch()
        let pin = focusFixtureBuilding(in: app)
        let focusedPinX = pin.frame.midX
        XCTAssertEqual(focusedPinX, app.frame.midX, accuracy: 36)

        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.35))
        let end = start.withOffset(CGVector(dx: 66, dy: 0))
        start.press(forDuration: 0.15, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.35)

        let pannedPinX = pin.frame.midX
        let pannedPinY = pin.frame.midY
        XCTAssertGreaterThan(abs(pannedPinX - focusedPinX), 20)
        pin.tap()
        assertFixtureDetail(in: app)

        goBack(in: app)
        XCTAssertTrue(mapHeader(in: app).waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(pin.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(pin.frame.midX, pannedPinX, accuracy: 20)
        XCTAssertEqual(pin.frame.midY, pannedPinY, accuracy: 20)
        attachScreenshot(of: app, named: "map-after-back")
    }

    @MainActor
    func testFavoritesFilterPersistsAcrossTabsAndUpdatesAfterRemovingFavorite() {

        let app = launch(environment: ["MIA_TEST_FAVORITE_IDS": "999,42"])
        let building = buildingRow(in: app)
        let otherBuilding = app.staticTexts["buildings.row.43"]
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        XCTAssertTrue(otherBuilding.exists)
        let filter = app.buttons["home.favorites.filter"]
        filter.tap()
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        XCTAssertFalse(otherBuilding.exists)
        attachScreenshot(of: app, named: "favorites-active")

        selectTab("Map", in: app)
        XCTAssertTrue(mapHeader(in: app).waitForExistence(timeout: timeout), app.debugDescription)
        selectTab("Home", in: app)
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        XCTAssertFalse(otherBuilding.exists)

        building.tap()
        assertFixtureDetail(in: app)
        app.buttons["building.favorite.toggle"].tap()
        goBack(in: app)
        assertFavoritesState("home.favorites.empty", in: app)
        XCTAssertFalse(building.exists)

        app.buttons["Show All Buildings"].tap()
        XCTAssertTrue(building.waitForExistence(timeout: timeout))
        XCTAssertTrue(otherBuilding.exists)
    }

    @MainActor
    func testFavoritesFollowFeedOrder() {

        let app = launch(environment: ["MIA_TEST_FAVORITE_IDS": "43,42"])
        app.buttons["home.favorites.filter"].tap()

        let house = buildingRow(in: app)
        let library = app.staticTexts["buildings.row.43"]
        XCTAssertTrue(house.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertTrue(library.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertLessThan(house.frame.minY, library.frame.minY)
    }

    @MainActor
    func testFavoritesWithNoSavedBuildingsShowsEmptyState() {

        let app = launch()
        app.buttons["home.favorites.filter"].tap()
        assertFavoritesState("home.favorites.empty", in: app)
        attachScreenshot(of: app, named: "home-favorites-empty")
        XCTAssertFalse(buildingRow(in: app).exists)
    }

    @MainActor
    func testLoadingFavoritesCanReturnToFullFeed() {

        let app = launch(environment: ["MIA_TEST_FAVORITES_STATE": "loading"])
        let filter = app.buttons["home.favorites.filter"]
        filter.tap()
        assertFavoritesState("home.favorites.loading", in: app)
        attachScreenshot(of: app, named: "home-favorites-loading")
        filter.tap()
        XCTAssertTrue(buildingRow(in: app).waitForExistence(timeout: timeout))
    }

    @MainActor
    func testUnavailableFavoritesCanReturnToFullFeed() {

        let app = launch(environment: ["MIA_TEST_FAVORITES_STATE": "unavailable"])
        let filter = app.buttons["home.favorites.filter"]
        filter.tap()
        assertFavoritesState("home.favorites.unavailable", in: app)
        attachScreenshot(of: app, named: "home-favorites-unavailable")
        filter.tap()
        XCTAssertTrue(buildingRow(in: app).waitForExistence(timeout: timeout))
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
    private func buildingRow(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["buildings.row.42"]
    }

    @MainActor
    private func chooseHomeCardSetting(_ label: String, in app: XCUIApplication) {

        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(settings.label, "Settings")
        settings.tap()

        let done = app.buttons["home.settings.done"]
        XCTAssertTrue(done.waitForExistence(timeout: timeout), app.debugDescription)
        let button = app.buttons[label]
        if !button.exists && !app.staticTexts[label].exists {
            app.swipeUp()
        }
        let option = button.exists ? button : app.staticTexts[label]
        XCTAssertTrue(option.waitForExistence(timeout: timeout), app.debugDescription)
        option.tap()
        done.tap()
    }

    @MainActor
    private func mapHeader(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["map.header.logo"]
    }

    @MainActor
    private func assertFixtureDetail(in app: XCUIApplication) {

        let title = app.staticTexts["building.detail.title"]
        XCTAssertTrue(title.waitForExistence(timeout: timeout), app.debugDescription)
        XCTAssertEqual(title.label, "Fixture House")
    }

    @MainActor
    private func selectTab(_ name: String, in app: XCUIApplication) {

        let tab = app.tabBars.buttons[name]
        XCTAssertTrue(tab.waitForExistence(timeout: timeout), app.debugDescription)
        tab.tap()
    }

    @MainActor
    private func goBack(in app: XCUIApplication) {
        app.navigationBars.buttons.firstMatch.tap()
    }

    @MainActor
    private func assertFavoritesState(_ identifier: String, in app: XCUIApplication) {

        let state = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(state.waitForExistence(timeout: timeout), app.debugDescription)
    }

    @MainActor
    private func attachScreenshot(of app: XCUIApplication, named name: String) {

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func launch(
        failFirstRequest: Bool = false,
        environment: [String: String] = [:],
        additionalArguments: [String] = []
    ) -> XCUIApplication {

        let app = XCUIApplication()
        app.launchArguments = ["--mia-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            + additionalArguments
        if failFirstRequest {
            app.launchArguments.append("--mia-fail-first-buildings")
        }
        app.launchEnvironment = environment.merging([
            "MIA_TEST_HOME_CARD_DEFAULTS_SUITE": "mia.ui-tests.home-cards.\(UUID().uuidString)"
        ]) { current, _ in current }
        app.launch()
        return app
    }
}
