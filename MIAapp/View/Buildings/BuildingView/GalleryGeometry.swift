import CoreGraphics

struct GalleryGeometry {

    let viewport: CGSize
    let image: CGSize

    var fitted: CGSize {

        guard image.width > 0, image.height > 0 else { return .zero }
        let scale = min(viewport.width / image.width, viewport.height / image.height)
        return CGSize(width: image.width * scale, height: image.height * scale)
    }

    var fillScale: CGFloat {

        let size = fitted
        guard size.width > 0, size.height > 0 else { return 1 }
        return max(viewport.width / size.width, viewport.height / size.height)
    }

    static func zoomRect(center: CGPoint, image: CGSize, viewport: CGSize, scale: CGFloat) -> CGRect {

        let size = CGSize(width: viewport.width / scale, height: viewport.height / scale)
        let limit = self.limit(content: image, viewport: size)
        return CGRect(
            x: min(limit.x, max(0, center.x - size.width / 2)),
            y: min(limit.y, max(0, center.y - size.height / 2)),
            width: size.width,
            height: size.height
        )
    }

    func overflow(scale: CGFloat) -> CGPoint {

        let size = fitted
        return Self.limit(content: CGSize(width: size.width * scale, height: size.height * scale), viewport: viewport)
    }

    func reprojectedOffset(_ offset: CGPoint, from previous: GalleryGeometry, scale: CGFloat) -> CGPoint {

        let previousWidth = previous.fitted.width
        guard previousWidth > 0 else { return .zero }
        let ratio = fitted.width / previousWidth
        return clamped(CGPoint(x: offset.x * ratio, y: offset.y * ratio), scale: scale)
    }

    func clamped(_ offset: CGPoint, scale: CGFloat) -> CGPoint {

        let limit = overflow(scale: scale)
        return CGPoint(
            x: min(limit.x / 2, max(-limit.x / 2, offset.x)),
            y: min(limit.y / 2, max(-limit.y / 2, offset.y))
        )
    }

    static func limit(content: CGSize, viewport: CGSize) -> CGPoint {

        CGPoint(
            x: max(0, content.width - viewport.width),
            y: max(0, content.height - viewport.height)
        )
    }
}

struct GallerySwipe {

    let start: CGPoint
    let offset: CGFloat
    let limit: CGFloat
    let tolerance: CGFloat
    let allowsDismissal: Bool

    private var furthestX: CGFloat
    private var reversed = false
    private(set) var isDismissing = false
    private var horizontal = false

    init(start: CGPoint, offset: CGFloat, limit: CGFloat, tolerance: CGFloat, allowsDismissal: Bool = false) {

        self.start = start
        self.offset = offset
        self.limit = limit
        self.tolerance = tolerance
        self.allowsDismissal = allowsDismissal
        furthestX = start.x
    }

    mutating func move(to point: CGPoint) {

        let dx = abs(point.x - start.x)
        let dy = point.y - start.y
        if allowsDismissal && !isDismissing && !horizontal {
            if dx >= 12 && dx >= abs(dy) {
                horizontal = true
            } else if dy >= 12 && dy >= 2 * dx && point.y > start.y {
                isDismissing = true
            }
        }
        let retreat = point.x - furthestX
        if abs(retreat) > 6 && (furthestX - start.x) * retreat < 0 {
            reversed = true
        }
        if dx > abs(furthestX - start.x) {
            furthestX = point.x
        }
    }

    func dismissalDistance(at point: CGPoint) -> CGFloat {

        guard isDismissing else { return 0 }
        return max(0, point.y - start.y)
    }

    mutating func pageStep(at end: CGPoint) -> Int? {

        move(to: end)
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard !isDismissing, !reversed, abs(dx) >= 60, abs(dx) >= 2 * abs(dy) else { return nil }
        if dx < 0 && abs(limit - offset) <= tolerance { return 1 }
        if dx > 0 && abs(offset) <= tolerance { return -1 }
        return nil
    }
}
