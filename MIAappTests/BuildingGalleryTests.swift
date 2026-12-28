import XCTest
@testable import MIA

final class BuildingGalleryTests: XCTestCase {

    func testFitAndOverflow() {

        let viewport = CGSize(width: 400, height: 800)
        let formats: [(CGSize, CGSize)] = [
            (CGSize(width: 100, height: 800), CGSize(width: 100, height: 800)),
            (CGSize(width: 800, height: 400), CGSize(width: 400, height: 200)),
            (CGSize(width: 600, height: 600), CGSize(width: 400, height: 400)),
            (CGSize(width: 2000, height: 100), CGSize(width: 400, height: 20))
        ]
        for (image, expected) in formats {
            let geometry = GalleryGeometry(viewport: viewport, image: image)
            let fit = geometry.fitted
            XCTAssertEqual(fit, expected)
            XCTAssertEqual(GalleryGeometry.limit(content: fit, viewport: viewport), .zero)
            let filled = CGSize(width: fit.width * geometry.fillScale, height: fit.height * geometry.fillScale)
            XCTAssertGreaterThanOrEqual(filled.width, viewport.width)
            XCTAssertGreaterThanOrEqual(filled.height, viewport.height)
            XCTAssertEqual(GalleryGeometry.limit(content: filled, viewport: viewport).x
                * GalleryGeometry.limit(content: filled, viewport: viewport).y, 0)
        }
        let content = CGSize(width: 200, height: 1600)
        XCTAssertEqual(GalleryGeometry.limit(content: content, viewport: viewport), CGPoint(x: 0, y: 800))
    }

    func testPanStopsAtImageEdges() {

        let geometry = GalleryGeometry(viewport: CGSize(width: 400, height: 800), image: CGSize(width: 400, height: 400))
        let drag = CGPoint(x: -900, y: 900)
        XCTAssertEqual(geometry.clamped(drag, scale: 1), .zero)
        XCTAssertEqual(geometry.clamped(drag, scale: 2), CGPoint(x: -200, y: 0))
        XCTAssertEqual(geometry.clamped(drag, scale: 4), CGPoint(x: -600, y: 400))
    }

    func testRotationPreservesVisibleImageCenter() {

        let image = CGSize(width: 1600, height: 800)
        let landscape = GalleryGeometry(viewport: CGSize(width: 800, height: 400), image: image)
        let portrait = GalleryGeometry(viewport: CGSize(width: 400, height: 800), image: image)
        let offset = CGPoint(x: 200, y: 120)
        let rotated = portrait.reprojectedOffset(offset, from: landscape, scale: 4)
        XCTAssertEqual(rotated, CGPoint(x: 100, y: 0))
        XCTAssertEqual(landscape.reprojectedOffset(rotated, from: portrait, scale: 4), CGPoint(x: 200, y: 0))
    }

    func testDoubleTapCentersDetailAndClampsEdges() {

        let viewport = CGSize(width: 400, height: 800)
        let image = CGSize(width: 400, height: 200)
        let rect = GalleryGeometry.zoomRect(
            center: CGPoint(x: 125, y: 120), image: image, viewport: viewport, scale: 4
        )
        XCTAssertEqual(rect, CGRect(x: 75, y: 0, width: 100, height: 200))
        let edge = GalleryGeometry.zoomRect(
            center: CGPoint(x: 399, y: 20), image: image, viewport: viewport, scale: 4
        )
        XCTAssertEqual(edge, CGRect(x: 300, y: 0, width: 100, height: 200))
        let portrait = GalleryGeometry.zoomRect(
            center: CGPoint(x: 100, y: 560), image: CGSize(width: 200, height: 800), viewport: viewport, scale: 2
        )
        XCTAssertEqual(portrait, CGRect(x: 0, y: 360, width: 200, height: 400))
    }

    func testPagingRequiresAnOutwardSwipeStartingAtTheEdge() {

        for direction in [-1, 1] {
            let dx = CGFloat(-direction * 120)
            let edge: CGFloat = direction == 1 ? 200 : 0
            XCTAssertNil(step(offset: 100, limit: 200, dx: dx))
            XCTAssertEqual(step(offset: edge, limit: 200, dx: dx), direction)
            XCTAssertEqual(step(offset: 0, limit: 0, dx: dx), direction)
            XCTAssertNil(step(offset: edge, limit: 200, dx: -dx))
            XCTAssertNil(step(offset: edge, limit: 200, dx: dx, dy: 61))
            XCTAssertNil(step(offset: edge, limit: 200, dx: dx / 3))
        }
    }

    func testThresholdAndPixelTolerance() {

        XCTAssertEqual(step(offset: 199.75, limit: 200, dx: -60, dy: 30), 1)
        XCTAssertNil(step(offset: 199, limit: 200, dx: -60))
        XCTAssertNil(step(offset: 200, limit: 200, dx: -59.9))
        XCTAssertNil(step(offset: 201, limit: 200, dx: -80))
        XCTAssertNil(step(offset: 0, limit: 0, dx: 0, dy: 200))
    }

    func testReversalCancelsPaging() {

        var swipe = GallerySwipe(start: .zero, offset: 0, limit: 0, tolerance: 0.5)
        swipe.move(to: CGPoint(x: 120, y: 0))
        XCTAssertNil(swipe.pageStep(at: CGPoint(x: 90, y: 0)))
    }

    func testGradualReversalCancelsPagingInBothDirections() {

        for direction: CGFloat in [-1, 1] {

            var swipe = GallerySwipe(start: .zero, offset: 0, limit: 0, tolerance: 0.5)
            for distance: CGFloat in [120, 115, 110, 105] {
                swipe.move(to: CGPoint(x: direction * distance, y: 0))
            }
            XCTAssertNil(swipe.pageStep(at: CGPoint(x: direction * 100, y: 0)))
        }
    }

    func testSmallFingerMovementDoesNotCancelEdgeSwipe() {

        var swipe = GallerySwipe(start: .zero, offset: 200, limit: 200, tolerance: 0.5)
        swipe.move(to: CGPoint(x: -72, y: 0))
        swipe.move(to: CGPoint(x: -70, y: 1))
        XCTAssertEqual(swipe.pageStep(at: CGPoint(x: -90, y: 2)), 1)
    }

    func testDownwardDragTracksFingerAndExcludesPaging() {

        var swipe = GallerySwipe(start: .zero, offset: 0, limit: 0, tolerance: 0.5, allowsDismissal: true)
        swipe.move(to: CGPoint(x: 4, y: 30))
        XCTAssertEqual(swipe.dismissalDistance(at: CGPoint(x: 4, y: 110)), 110)
        XCTAssertEqual(swipe.dismissalDistance(at: CGPoint(x: 4, y: -4)), 0)
        XCTAssertNil(swipe.pageStep(at: CGPoint(x: -120, y: 20)))
    }

    func testHorizontalAndUpwardGesturesDoNotStartDismissal() {

        for start in [CGPoint(x: 40, y: 10), CGPoint(x: 0, y: -60), CGPoint(x: 40, y: 50)] {
            var swipe = GallerySwipe(start: .zero, offset: 0, limit: 0, tolerance: 0.5, allowsDismissal: true)
            swipe.move(to: start)
            XCTAssertEqual(swipe.dismissalDistance(at: start), 0)
        }
    }

    func testVerticalDragAtZoomedEdgeCannotDismiss() {

        for offset in [0.0, 200.0] {
            var swipe = GallerySwipe(start: .zero, offset: offset, limit: 200, tolerance: 0.5)
            let end = CGPoint(x: 3, y: 180)
            swipe.move(to: end)
            XCTAssertEqual(swipe.dismissalDistance(at: end), 0)
            XCTAssertNil(swipe.pageStep(at: end))
        }
    }

    private func step(offset: CGFloat, limit: CGFloat, dx: CGFloat, dy: CGFloat = 0) -> Int? {

        var swipe = GallerySwipe(start: .zero, offset: offset, limit: limit, tolerance: 0.5)
        return swipe.pageStep(at: CGPoint(x: dx, y: dy))
    }
}
