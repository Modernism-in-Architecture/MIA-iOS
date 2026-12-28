import SwiftUI

struct BuildingSwipeGalleryView: View {

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {

        GeometryReader { proxy in
            GalleryContainer(
                gallery: gallery,
                insets: proxy.safeAreaInsets,
                closeGallery: { dismiss() }
            )
            .ignoresSafeArea()
        }
        .presentationBackground(.clear)
        .statusBarHidden(true)
        .preferredColorScheme(.dark)
    }

    let gallery: GalleryPresentation
}

private struct GalleryContainer: UIViewControllerRepresentable {

    let gallery: GalleryPresentation
    let insets: EdgeInsets
    let closeGallery: () -> Void

    func makeUIViewController(context: Context) -> UIHostingController<GalleryContent> {

        let drag = GalleryDrag()
        let controller = UIHostingController(rootView: content(drag: drag))
        controller.safeAreaRegions = []
        controller.view.backgroundColor = .clear
        drag.surface = controller.view
        return controller
    }

    func updateUIViewController(_ controller: UIHostingController<GalleryContent>, context: Context) {
        controller.rootView = content(drag: controller.rootView.drag)
    }

    private func content(drag: GalleryDrag) -> GalleryContent {
        GalleryContent(gallery: gallery, insets: insets, drag: drag, closeGallery: closeGallery)
    }
}

private struct GalleryContent: View {

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @Environment(\.accessibilityVoiceOverEnabled)
    private var voiceOverEnabled

    @AccessibilityFocusState
    private var focusedPage: Int?

    @State
    private var selection: Int

    @State
    private var direction = 1

    @State
    private var transitioning = false

    @State
    private var controlsVisible = true

    private let gallery: GalleryPresentation
    private let insets: EdgeInsets
    let drag: GalleryDrag
    private let closeGallery: () -> Void

    init(gallery: GalleryPresentation, insets: EdgeInsets, drag: GalleryDrag, closeGallery: @escaping () -> Void) {

        self.gallery = gallery
        self.insets = insets
        self.drag = drag
        self.closeGallery = closeGallery
        _selection = State(initialValue: gallery.id)
    }

    var body: some View {

        ZStack {
            BuildingSwipeGalleryImageView(
                url: gallery.images[selection].url,
                position: selection,
                count: gallery.images.count,
                changePage: changePage,
                toggleControls: toggleControls,
                drag: drag,
                closeGallery: closeGallery
            )
            .accessibilityFocused($focusedPage, equals: selection)
            .id(selection)
            .transition(.asymmetric(
                insertion: .move(edge: direction == 1 ? .trailing : .leading),
                removal: .move(edge: direction == 1 ? .leading : .trailing)
            ))
        }
        .clipped()
        .allowsHitTesting(!transitioning)
        .overlay(alignment: .bottom) {
            if controlsVisible && gallery.images.count > 1 {
                HStack(spacing: 10) {
                    Text("\(selection + 1) / \(gallery.images.count)")
                        .font(.caption.monospacedDigit())
                    GalleryPageIndicator(count: gallery.images.count, selection: selection)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .glassEffect(.regular, in: .capsule)
                .padding(.horizontal, 24)
                .padding(.bottom, insets.bottom + 12)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) {
            if controlsVisible {
                Button(role: .close) {
                    closeGallery()
                } label: {
                    Image(systemName: "xmark")
                        .fontWeight(.semibold)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding(.trailing, 16)
                .padding(.top, insets.top + 8)
                .accessibilityLabel("Close")
                .accessibilityIdentifier("building.gallery.close")
            }
        }
        .accessibilityAction(.escape) { closeGallery() }
        .onChange(of: voiceOverEnabled) { _, enabled in
            if enabled { controlsVisible = true }
        }
        .task(id: selection) {
            focusedPage = selection
        }
    }

    private func toggleControls() {

        guard !voiceOverEnabled, !transitioning else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
            controlsVisible.toggle()
        }
    }

    private func changePage(_ step: Int) {

        let next = selection + step
        guard !transitioning, gallery.images.indices.contains(next) else { return }
        direction = step
        transitioning = true
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25), completionCriteria: .removed) {
            selection = next
        } completion: {
            transitioning = false
        }
    }
}

final class GalleryDrag {

    weak var surface: UIView?

    func move(by distance: CGFloat) {
        surface?.transform = CGAffineTransform(translationX: 0, y: distance)
    }

    func reset() {

        UIView.animate(
            withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.22,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState]
        ) {
            self.surface?.transform = .identity
        }
    }
}

private struct GalleryPageIndicator: View {

    let count: Int
    let selection: Int

    var body: some View {

        let visibleCount = min(count, 7)
        let first = min(max(0, selection - visibleCount / 2), count - visibleCount)
        HStack(spacing: 5) {
            ForEach(first..<(first + visibleCount), id: \.self) { index in
                let continues = (index == first && first > 0) || (index == first + visibleCount - 1 && index + 1 < count)
                Circle()
                    .fill(.white.opacity(index == selection ? 1 : 0.45))
                    .frame(width: 6, height: 6)
                    .scaleEffect(continues ? 0.6 : 1)
            }
        }
    }
}
