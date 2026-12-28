import Photos
import SwiftUI
import UIKit

/// Shows a cached thumbnail for a photo or video asset.
struct PhotoThumb: View {
    let asset: PHAsset?
    var maxPixel: CGFloat = 1000
    var fill: Bool = true

    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?
    @State private var loadedID: String?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.tile
                if let image, loadedID == asset?.localIdentifier {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fill ? .fill : .fit)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .task(id: taskKey(for: geo.size)) {
                guard let asset else { return }
                let pixels = pixelSize(for: geo.size)
                let loaded = await library.image(for: asset, targetSize: pixels, fill: fill)
                guard !Task.isCancelled else { return }
                image = loaded
                loadedID = asset.localIdentifier
            }
        }
    }

    private func pixelSize(for size: CGSize) -> CGSize {
        var width = max(size.width * displayScale, 1)
        var height = max(size.height * displayScale, 1)
        let longest = max(width, height)
        if longest > maxPixel {
            let factor = maxPixel / longest
            width *= factor
            height *= factor
        }
        return CGSize(width: width.rounded(), height: height.rounded())
    }

    private func taskKey(for size: CGSize) -> String {
        let pixels = pixelSize(for: size)
        return "\(asset?.localIdentifier ?? "none")-\(Int(pixels.width))x\(Int(pixels.height))-\(fill ? "fill" : "fit")"
    }
}
