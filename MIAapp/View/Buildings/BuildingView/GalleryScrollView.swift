import UIKit
import UIKit.UIGestureRecognizerSubclass

final class GalleryScrollView: UIScrollView, UIScrollViewDelegate {

    var position = 0
    var count = 0
    var status = ""
    var changePage: (Int) -> Void = { _ in }
    var toggleControls: () -> Void = {}
    var closeGallery: () -> Void = {}
    weak var drag: GalleryDrag?

    private let photo = UIImageView()
    private var viewport = CGSize.zero
    private var fillScale: CGFloat = 1
    private var swipe: GallerySwipe?

    init() {

        super.init(frame: .zero)
        backgroundColor = .black
        delegate = self
        contentInsetAdjustmentBehavior = .never
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        minimumZoomScale = 1
        maximumZoomScale = 4
        bounces = false
        bouncesZoom = false
        photo.contentMode = .scaleAspectFit
        addSubview(photo)
        isAccessibilityElement = true
        accessibilityTraits = .image

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(didDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
        let singleTap = UITapGestureRecognizer(target: self, action: #selector(didTap))
        singleTap.require(toFail: doubleTap)
        addGestureRecognizer(singleTap)
        let tracker = GalleryTouchTracker()
        tracker.cancelsTouchesInView = false
        addGestureRecognizer(tracker)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func display(_ image: UIImage?) {

        if photo.image !== image {
            photo.image = image
            viewport = .zero
            endSwipe(at: nil)
            setZoomScale(1, animated: false)
            setNeedsLayout()
        }
        updateAccessibility()
    }

    override func layoutSubviews() {

        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0, viewport != bounds.size else { return }
        endSwipe(at: nil)
        let scale = viewport == .zero ? minimumZoomScale : zoomScale
        let center = CGPoint(
            x: contentSize.width > 0 ? (contentOffset.x + viewport.width / 2) / contentSize.width : 0.5,
            y: contentSize.height > 0 ? (contentOffset.y + viewport.height / 2) / contentSize.height : 0.5
        )
        viewport = bounds.size
        setZoomScale(1, animated: false)
        let geometry = GalleryGeometry(viewport: viewport, image: photo.image?.size ?? .zero)
        let size = geometry.fitted
        photo.frame = CGRect(origin: .zero, size: size)
        contentSize = size
        fillScale = geometry.fillScale
        maximumZoomScale = max(4, fillScale)
        setZoomScale(scale, animated: false)
        centerContent()
        let limit = GalleryGeometry.limit(content: contentSize, viewport: viewport)
        contentOffset = CGPoint(
            x: min(limit.x, max(0, center.x * contentSize.width - viewport.width / 2)) - contentInset.left,
            y: min(limit.y, max(0, center.y * contentSize.height - viewport.height / 2)) - contentInset.top
        )
        updateAccessibility()
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        photo.image == nil ? nil : photo
    }

    func scrollViewWillBeginZooming(_ scrollView: UIScrollView, with view: UIView?) {
        endSwipe(at: nil)
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        centerContent()
    }

    func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
        updateAccessibility()
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        updateAccessibility()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { updateAccessibility() }
    }

    private func centerContent() {

        let x = max(0, (viewport.width - contentSize.width) / 2)
        let y = max(0, (viewport.height - contentSize.height) / 2)
        let insets = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
        if contentInset != insets { contentInset = insets }
    }

    @objc private func didTap() {

        guard !UIAccessibility.isVoiceOverRunning else { return }
        toggleControls()
    }

    @objc private func didDoubleTap(_ gesture: UITapGestureRecognizer) {

        guard photo.image != nil else { return }
        swipe = nil
        guard zoomScale == minimumZoomScale else {
            resetZoom()
            return
        }
        let rect = GalleryGeometry.zoomRect(
            center: gesture.location(in: photo),
            image: photo.bounds.size,
            viewport: viewport,
            scale: fillScale
        )
        zoom(to: rect, animated: !UIAccessibility.isReduceMotionEnabled)
    }

    private func resetZoom() {
        setZoomScale(minimumZoomScale, animated: !UIAccessibility.isReduceMotionEnabled)
    }

    fileprivate func beginSwipe(at point: CGPoint) -> Bool {

        guard !isZooming, !isZoomAnimating, traitCollection.displayScale > 0 else {
            swipe = nil
            return false
        }
        let limit = GalleryGeometry.limit(content: contentSize, viewport: viewport)
        let offset = contentOffset.x + adjustedContentInset.left
        let tolerance = 1 / traitCollection.displayScale
        let allowsDismissal = zoomScale == minimumZoomScale
        guard allowsDismissal || abs(offset) <= tolerance || abs(limit.x - offset) <= tolerance else {
            swipe = nil
            return false
        }
        swipe = GallerySwipe(
            start: point,
            offset: offset,
            limit: limit.x,
            tolerance: tolerance,
            allowsDismissal: allowsDismissal
        )
        return true
    }

    fileprivate func moveSwipe(to point: CGPoint) -> Bool {

        guard var swipe else { return false }
        let dx = abs(point.x - swipe.start.x)
        let dy = abs(point.y - swipe.start.y)
        if !swipe.allowsDismissal && dy >= 12 && dy > dx {
            self.swipe = nil
            return false
        }
        swipe.move(to: point)
        self.swipe = swipe
        if swipe.isDismissing {
            drag?.move(by: swipe.dismissalDistance(at: point))
        }
        return true
    }

    fileprivate func endSwipe(at point: CGPoint?) {

        defer { swipe = nil }
        guard var swipe else { return }
        if swipe.isDismissing {
            if let point, swipe.dismissalDistance(at: point) >= 120 {
                closeGallery()
            } else {
                drag?.reset()
            }
        } else if let point, let step = swipe.pageStep(at: point) {
            changePage(step)
        }
    }

    private func updateAccessibility() {

        accessibilityValue = photo.image == nil ? status : Double(zoomScale).formatted(.percent)
        var actions: [UIAccessibilityCustomAction] = []
        if position > 0 {
            actions.append(action(String(localized: "Previous photo")) { $0.changePage(-1) })
        }
        if position + 1 < count {
            actions.append(action(String(localized: "Next photo")) { $0.changePage(1) })
        }
        if photo.image != nil {
            if zoomScale < maximumZoomScale {
                actions.append(action(String(localized: "Zoom in")) { $0.adjustZoom(by: 1) })
            }
            if zoomScale > minimumZoomScale {
                actions.append(action(String(localized: "Zoom out")) { $0.adjustZoom(by: -1) })
                actions.append(action(String(localized: "Reset zoom")) { $0.resetZoom() })
            }
            let limit = GalleryGeometry.limit(content: contentSize, viewport: viewport)
            let x = contentOffset.x + contentInset.left
            let y = contentOffset.y + contentInset.top
            if x > 0 {
                actions.append(action(String(localized: "View left")) { $0.pan(dx: -1, dy: 0) })
            }
            if x < limit.x {
                actions.append(action(String(localized: "View right")) { $0.pan(dx: 1, dy: 0) })
            }
            if y > 0 {
                actions.append(action(String(localized: "View above")) { $0.pan(dx: 0, dy: -1) })
            }
            if y < limit.y {
                actions.append(action(String(localized: "View below")) { $0.pan(dx: 0, dy: 1) })
            }
        }
        accessibilityCustomActions = actions
    }

    private func action(
        _ name: String,
        perform: @escaping (GalleryScrollView) -> Void
    ) -> UIAccessibilityCustomAction {

        UIAccessibilityCustomAction(name: name) { [weak self] _ in
            guard let self else { return false }
            perform(self)
            return true
        }
    }

    private func adjustZoom(by step: CGFloat) {

        let scale = min(maximumZoomScale, max(minimumZoomScale, zoomScale + step))
        setZoomScale(scale, animated: false)
        updateAccessibility()
        UIAccessibility.post(notification: .announcement, argument: accessibilityValue)
    }

    private func pan(dx: CGFloat, dy: CGFloat) {

        let limit = GalleryGeometry.limit(content: contentSize, viewport: viewport)
        let x = contentOffset.x + contentInset.left + dx * viewport.width / 2
        let y = contentOffset.y + contentInset.top + dy * viewport.height / 2
        contentOffset = CGPoint(
            x: min(limit.x, max(0, x)) - contentInset.left,
            y: min(limit.y, max(0, y)) - contentInset.top
        )
        updateAccessibility()
    }
}

// Observe the original contact before the scroll view's pan recognizer starts moving the image.
private final class GalleryTouchTracker: UIGestureRecognizer {

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {

        guard state == .possible, touches.count == 1, let touch = touches.first else {
            (view as? GalleryScrollView)?.endSwipe(at: nil)
            state = .cancelled
            return
        }
        if (view as? GalleryScrollView)?.beginSwipe(at: touch.location(in: nil)) != true {
            state = .failed
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {

        guard let touch = touches.first else { return }
        guard (view as? GalleryScrollView)?.moveSwipe(to: touch.location(in: nil)) == true else {
            state = state == .possible ? .failed : .cancelled
            return
        }
        state = state == .possible ? .began : .changed
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {

        (view as? GalleryScrollView)?.endSwipe(at: touches.first?.location(in: nil))
        state = state == .possible ? .failed : .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {

        (view as? GalleryScrollView)?.endSwipe(at: nil)
        state = .cancelled
    }
}
