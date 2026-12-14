import SwiftUI
import MIACoreNetworking

struct CatalogBuildingThumbnail: View {

    @State
    private var image: UIImage?

    let url: URL?

    var body: some View {

        Color.secondary.opacity(0.12)
            .frame(width: 44, height: 44)
            .overlay {

                if let image {

                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {

                    Image(systemName: "photo")
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                }
            }
            .clipShape(.rect(cornerRadius: 6))
            .accessibilityHidden(true)
            .task {

                guard let url, image == nil else { return }
                let result = await MIAClient.downloadImage(from: url)
                guard !Task.isCancelled, case .success(let downloadedImage) = result else { return }
                image = downloadedImage
            }
    }
}
