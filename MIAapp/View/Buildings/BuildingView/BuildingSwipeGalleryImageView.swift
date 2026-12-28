import MIACoreNetworking
import SwiftUI

struct BuildingSwipeGalleryImageView: View {

    let url: URL
    let position: Int
    let count: Int
    let changePage: (Int) -> Void
    let toggleControls: () -> Void
    let drag: GalleryDrag
    let closeGallery: () -> Void

    @State
    private var state: LoadingState<UIImage> = .loading

    var body: some View {

        GalleryViewport(
            image: image,
            position: position,
            count: count,
            status: status,
            changePage: changePage,
            toggleControls: toggleControls,
            drag: drag,
            closeGallery: closeGallery
        )
            .overlay {
                switch state {
                case .loading:
                    ProgressView()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                case .error:
                    Label("No image found", systemImage: "photo")
                        .foregroundStyle(.white)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                case .success:
                    EmptyView()
                }
            }
            .accessibilityIdentifier("building.gallery.page.\(position)")
            .task(id: url) {
                state = .loading
                let result = await MIAClient.downloadImage(from: url)
                guard !Task.isCancelled else { return }
                switch result {
                case .success(let image):
                    state = .success(image)
                case .failure:
                    state = .error(.unknown)
                }
            }
    }

    private var image: UIImage? {

        guard case .success(let image) = state else { return nil }
        return image
    }

    private var status: String {

        switch state {
        case .loading:
            return String(localized: "Loading")
        case .error:
            return String(localized: "No image found")
        case .success:
            return String(localized: "Photo")
        }
    }
}

private struct GalleryViewport: UIViewRepresentable {

    let image: UIImage?
    let position: Int
    let count: Int
    let status: String
    let changePage: (Int) -> Void
    let toggleControls: () -> Void
    let drag: GalleryDrag
    let closeGallery: () -> Void

    func makeUIView(context: Context) -> GallerySurface {
        GallerySurface()
    }

    func updateUIView(_ surface: GallerySurface, context: Context) {

        let view = surface.scrollView
        view.changePage = changePage
        view.toggleControls = toggleControls
        view.drag = drag
        view.closeGallery = closeGallery
        view.position = position
        view.count = count
        view.accessibilityLabel = String(localized: "Photo \(position + 1) of \(count)")
        view.status = status
        view.display(image)
    }
}

private final class GallerySurface: UIView {

    let scrollView = GalleryScrollView()

    init() {

        super.init(frame: .zero)
        clipsToBounds = true
        addSubview(scrollView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {

        super.layoutSubviews()
        scrollView.bounds.size = bounds.size
        scrollView.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }
}
