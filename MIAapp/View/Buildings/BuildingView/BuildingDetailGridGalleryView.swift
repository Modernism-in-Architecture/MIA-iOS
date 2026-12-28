import MIACore
import MIACoreUI
import SwiftUI

struct BuildingDetailGridGalleryView: View {

    let identifiableImageUrls: [IdentifiableURL]
    let focusTitle: () -> Void

    @State
    private var presentation: GalleryPresentation?

    @State
    private var origin: GalleryPresentation?

    @AccessibilityFocusState
    private var focusedPhoto: Int?

    var body: some View {

        LazyVGrid(columns: [GridItem(spacing: 10), GridItem()], spacing: 10) {
            ForEach(identifiableImageUrls.indices, id: \.self) { index in
                Button {
                    let gallery = GalleryPresentation(images: identifiableImageUrls, id: index)
                    origin = gallery
                    presentation = gallery
                } label: {
                    RoundedRectangle(cornerRadius: 10)
                        .aspectRatio(1, contentMode: .fill)
                        .overlay {
                            MIAAsyncImageView(identifiableImageUrls[index], background: .background)
                                .id(identifiableImageUrls[index].url)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .shadow(color: .shadow, radius: 3, x: 2, y: 2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Photo \(index + 1) of \(identifiableImageUrls.count)")
                .accessibilityHint("Open full screen")
                .accessibilityIdentifier("building.gallery.thumbnail.\(index)")
                .accessibilityFocused($focusedPhoto, equals: index)
            }
        }
        .fullScreenCover(item: $presentation, onDismiss: restoreFocus) { gallery in
            BuildingSwipeGalleryView(gallery: gallery)
        }
    }

    private func restoreFocus() {

        guard let origin else { return }
        self.origin = nil
        guard identifiableImageUrls.indices.contains(origin.id),
              identifiableImageUrls[origin.id].url == origin.images[origin.id].url else {
            focusTitle()
            return
        }
        focusedPhoto = origin.id
    }
}

struct GalleryPresentation: Identifiable {

    let images: [IdentifiableURL]
    let id: Int
}
