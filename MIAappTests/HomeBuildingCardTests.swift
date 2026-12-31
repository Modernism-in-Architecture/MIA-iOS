import MIACore
import SwiftUI
import XCTest
@testable import MIA

final class HomeBuildingCardTests: XCTestCase {

    func testPhotoCardReservesTheLargerOfPhotoStripAndBookmark() {

        let layout = HomePhotoCardLayout(inset: 12)
        for width: CGFloat in [300, 370] {

            XCTAssertEqual(layout.height(width: width, glassHeight: 72, symbolHeight: 0), width / 1.05)
            XCTAssertEqual(layout.height(width: width, glassHeight: 300, symbolHeight: 50), 312 + width / 4)
            XCTAssertEqual(layout.height(width: width, glassHeight: 300, symbolHeight: 100), 420)
        }
    }

    func testGlassCaptionReservesPhotoStripAndBookmarkWithoutOuterInset() {

        let layout = HomePhotoCardLayout(inset: 0)
        for width: CGFloat in [300, 370] {

            XCTAssertEqual(layout.height(width: width, glassHeight: 72, symbolHeight: 0), width / 1.05)
            XCTAssertEqual(layout.height(width: width, glassHeight: 300, symbolHeight: 50), 300 + width / 4)
            XCTAssertEqual(layout.height(width: width, glassHeight: 300, symbolHeight: 100), 408)
        }
    }

    @MainActor
    func testHomeCaptionsGrowWhileNonemptySearchTextKeepsSingleLineLimit() {

        let baba = building(name: "Baba", city: "Prague (Praha)", country: "Czechia")
        let long = building(
            name: "Museum of Modern Architecture and Industrial Design",
            city: "Neustadt an der Weinstraße",
            country: "Federal Republic of Germany"
        )
        for width: CGFloat in [300, 370] {

            for typeface in [HomeBuildingTitleTypeface.jost, .system, .bauhaus] {

                for mode in [HomeBuildingCardDisplayMode.classic, .textOnPhoto, .photoFocusWide, .glassCaption] {

                    let shortHeight = height(baba, width: width, mode: mode, typeface: typeface)
                    let longHeight = height(long, width: width, mode: mode, typeface: typeface)
                    XCTAssertGreaterThan(longHeight, shortHeight)
                    if mode == .classic {
                        XCTAssertGreaterThan(shortHeight, width / 1.3 + 32 + 100)
                    } else {
                        XCTAssertGreaterThanOrEqual(shortHeight, width / 1.05 - 1)
                        XCTAssertGreaterThan(longHeight, width / 1.05)
                    }
                }
            }
            XCTAssertEqual(
                height(baba, width: width, searchText: "B"),
                height(long, width: width, searchText: "M"),
                accuracy: 1
            )
        }
    }

    private func building(name: String, city: String, country: String) -> Building {

        Building(
            id: 42,
            name: name,
            yearOfConstruction: "",
            city: city,
            country: country,
            feedImage: nil,
            previewImage: nil,
            coordinate: .init()
        )
    }

    @MainActor
    private func height(
        _ building: Building,
        width: CGFloat,
        mode: HomeBuildingCardDisplayMode = .classic,
        typeface: HomeBuildingTitleTypeface = .jost,
        searchText: String = ""
    ) -> CGFloat {

        let card = BuildingsListCellView(
            building: building,
            searchText: searchText,
            displayMode: mode,
            titleTypeface: typeface,
            isHomeCard: true
        )
        .environmentObject(BookmarksViewModel())
        .dynamicTypeSize(.accessibility5)
        .frame(width: width)
        let host = UIHostingController(rootView: card)
        return host.sizeThatFits(in: CGSize(width: width, height: 3000)).height
    }
}
