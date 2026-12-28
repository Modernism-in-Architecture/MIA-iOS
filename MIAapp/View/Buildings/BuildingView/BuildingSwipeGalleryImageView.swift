import MIACoreNetworking
import SwiftUI

struct BuildingSwipeGalleryImageView: View {

    let url: URL
    let position: Int
    let count: Int
    let changePage: (Int) -> Void
    let toggleControls: () -> Void
    @Binding
    var dragDistance: CGFloat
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
            dragDistance: $dragDistance,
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
