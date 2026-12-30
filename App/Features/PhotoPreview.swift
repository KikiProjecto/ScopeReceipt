import SwiftUI
import UIKit
import ImageIO
import ScopeReceiptCore

struct PhotoPreview: View {
    let asset: MediaAsset
    let root: URL
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: ReceiptDesign.insetRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: ReceiptDesign.insetRadius, style: .continuous)
                            .strokeBorder(ReceiptDesign.hairline, lineWidth: 1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .accessibilityLabel("Selected photo preview. Review the image for private details before exporting.")
            } else if failed {
                Label("Photo unavailable. Unlock and retry; export will not silently omit it.", systemImage: "photo.badge.exclamationmark")
                    .font(.subheadline)
                    .foregroundStyle(ReceiptDesign.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(ReceiptDesign.amountSurface, in: RoundedRectangle(cornerRadius: ReceiptDesign.insetRadius, style: .continuous))
            } else {
                ProgressView("Loading photo preview…")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .background(ReceiptDesign.amountSurface, in: RoundedRectangle(cornerRadius: ReceiptDesign.insetRadius, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity)
        .task(id: asset.id) {
            do {
                let fileStore = try MediaFileStore(root: root)
                let url = try fileStore.url(for: asset.derivativePath)
                let thumbnail = await Task.detached(priority: .utility) { () -> CGImage? in
                    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
                    return CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 800
                    ] as CFDictionary)
                }.value
                if let thumbnail { image = UIImage(cgImage: thumbnail) } else { failed = true }
            } catch { failed = true }
        }
    }
}
