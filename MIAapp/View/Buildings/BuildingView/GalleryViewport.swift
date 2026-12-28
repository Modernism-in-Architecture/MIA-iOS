import SwiftUI

struct GalleryViewport: View {

    let image: UIImage?
    let position: Int
    let count: Int
    let status: String
    let changePage: (Int) -> Void
    let toggleControls: () -> Void
    @Binding var dragDistance: CGFloat
    let closeGallery: () -> Void

    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scale: CGFloat = 1
    @State private var offset = CGPoint.zero
    @State private var swipe: GallerySwipe?
    @State private var startOffset = CGPoint.zero
    @State private var pinchScale: CGFloat?
    @State private var ignoreDrag = false
    @GestureState private var dragging = false
    @GestureState
    private var pinching = false

    var body: some View {

        GeometryReader { proxy in
            let geometry = GalleryGeometry(viewport: proxy.size, image: image?.size ?? .zero)
            ZStack {
                Color.black
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: geometry.fitted.width, height: geometry.fitted.height)
                        .scaleEffect(scale)
                        .offset(x: offset.x, y: offset.y)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(taps(geometry))
            .simultaneousGesture(pan(geometry))
            .simultaneousGesture(pinch(geometry))
            .onChange(of: dragging) { _, active in
                if !active { finishDrag() }
            }
            .onChange(of: pinching) { _, active in
                if !active { pinchScale = nil }
            }
            .onChange(of: proxy.size) { previousSize, _ in

                finishDrag()
                let previous = GalleryGeometry(viewport: previousSize, image: geometry.image)
                offset = geometry.reprojectedOffset(offset, from: previous, scale: scale)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Photo \(position + 1) of \(count)")
            .accessibilityValue(image == nil ? status : Double(scale).formatted(.percent))
            .accessibilityAddTraits(.isImage)
            .accessibilityActions {
                if position > 0 {
                    Button("Previous photo") { changePage(-1) }
                }
                if position + 1 < count {
                    Button("Next photo") { changePage(1) }
                }
                if image != nil {
                    zoomActions(geometry)
                }
            }
        }
    }

    private func taps(_ geometry: GalleryGeometry) -> some Gesture {

        SpatialTapGesture(count: 2)
            .onEnded { value in
                guard image != nil else { return }
                if scale > 1 {
                    zoom(to: 1, offset: .zero)
                } else {
                    let center = CGPoint(
                        x: value.location.x - (geometry.viewport.width - geometry.fitted.width) / 2,
                        y: value.location.y - (geometry.viewport.height - geometry.fitted.height) / 2
                    )
                    let target = geometry.fillScale
                    let rect = GalleryGeometry.zoomRect(
                        center: center, image: geometry.fitted, viewport: geometry.viewport, scale: target
                    )
                    zoom(to: target, offset: CGPoint(
                        x: (geometry.fitted.width / 2 - rect.midX) * target,
                        y: (geometry.fitted.height / 2 - rect.midY) * target
                    ))
                }
            }
            .exclusively(before: TapGesture().onEnded { toggleControls() })
    }

    private func zoom(to target: CGFloat, offset: CGPoint) {

        withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) {
            scale = target
            self.offset = offset
        }
    }

    private func pinch(_ geometry: GalleryGeometry) -> some Gesture {

        MagnifyGesture()
            .updating($pinching) { _, active, _ in active = true }
            .onChanged { value in
                guard image != nil else { return }
                if pinchScale == nil {
                    pinchScale = scale
                    startOffset = offset
                    swipe = nil
                    dragDistance = 0
                    ignoreDrag = dragging
                }
                guard let pinchScale else { return }
                let target = min(max(4, geometry.fillScale), max(1, pinchScale * value.magnification))
                let ratio = target / pinchScale
                let anchor = value.startAnchor
                let x = (anchor.x - 0.5) * geometry.viewport.width
                let y = (anchor.y - 0.5) * geometry.viewport.height
                offset = geometry.clamped(CGPoint(
                    x: x + (startOffset.x - x) * ratio,
                    y: y + (startOffset.y - y) * ratio
                ), scale: target)
                scale = target
            }
            .onEnded { _ in pinchScale = nil }
    }

    private func pan(_ geometry: GalleryGeometry) -> some Gesture {

        DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                guard !ignoreDrag, pinchScale == nil else { return }
                if swipe == nil {
                    startOffset = offset
                    let limit = geometry.overflow(scale: scale).x
                    swipe = GallerySwipe(
                        start: value.startLocation,
                        offset: limit / 2 - offset.x,
                        limit: limit,
                        tolerance: 1 / displayScale,
                        allowsDismissal: scale == 1
                    )
                }
                swipe?.move(to: value.location)
                if let swipe, swipe.isDismissing {
                    dragDistance = swipe.dismissalDistance(at: value.location)
                } else if scale > 1 {
                    offset = geometry.clamped(CGPoint(
                        x: startOffset.x + value.translation.width,
                        y: startOffset.y + value.translation.height
                    ), scale: scale)
                }
            }
            .onEnded { value in
                guard var swipe, !ignoreDrag, pinchScale == nil else { return }
                self.swipe = nil
                if swipe.isDismissing && swipe.dismissalDistance(at: value.location) >= 120 {
                    closeGallery()
                } else if let step = swipe.pageStep(at: value.location) {
                    changePage(step)
                } else if scale > 1 && !reduceMotion {
                    let predicted = value.predictedEndTranslation
                    let target = geometry.clamped(CGPoint(
                        x: startOffset.x + predicted.width,
                        y: startOffset.y + predicted.height
                    ), scale: scale)
                    withAnimation(.smooth(duration: 0.3)) { offset = target }
                }
            }
    }

    private func finishDrag() {

        swipe = nil
        ignoreDrag = false
        if dragDistance > 0 {
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.22)) { dragDistance = 0 }
        }
    }

    @ViewBuilder
    private func zoomActions(_ geometry: GalleryGeometry) -> some View {

        let limit = geometry.overflow(scale: scale)
        if scale < max(4, geometry.fillScale) {
            Button("Zoom in") { zoom(to: min(scale + 1, max(4, geometry.fillScale)), offset: offset) }
        }
        if scale > 1 {
            Button("Zoom out") {
                let target = max(1, scale - 1)
                zoom(to: target, offset: geometry.clamped(offset, scale: target))
            }
            Button("Reset zoom") { zoom(to: 1, offset: .zero) }
        }
        if offset.x < limit.x / 2 {
            Button("View left") { move(geometry, x: 1, y: 0) }
        }
        if offset.x > -limit.x / 2 {
            Button("View right") { move(geometry, x: -1, y: 0) }
        }
        if offset.y < limit.y / 2 {
            Button("View above") { move(geometry, x: 0, y: 1) }
        }
        if offset.y > -limit.y / 2 {
            Button("View below") { move(geometry, x: 0, y: -1) }
        }
    }

    private func move(_ geometry: GalleryGeometry, x: CGFloat, y: CGFloat) {

        offset = geometry.clamped(CGPoint(
            x: offset.x + x * geometry.viewport.width / 2,
            y: offset.y + y * geometry.viewport.height / 2
        ), scale: scale)
    }
}
