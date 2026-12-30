import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ImageInfo: Sendable {
    let sourceBytes: Int64
    let pixelWidth: Int
    let pixelHeight: Int
}

enum MediaLimits {
    static let maximumSourceBytes: Int64 = 20 * 1_024 * 1_024
    static let maximumPixels = 40_000_000
    static let derivativeLongEdge = 2_000

    static func validateDimensions(width: Int, height: Int) throws {
        guard width > 0, height > 0 else { throw MediaImportError.invalidImage }
        guard width <= maximumPixels / height else { throw MediaImportError.pixelLimitExceeded }
    }
}

enum ImageProcessor {
    // Synchronous by contract: callers should serialize imports off the main actor.
    static func process(source: URL, derivative: URL) throws -> ImageInfo {
        try MediaFileIO.requireAbsent(derivative)
        return try autoreleasepool {
            try MediaFileIO.withStagingDirectory(in: derivative.deletingLastPathComponent()) { directory in
                // ImageIO reads only an owned, bounded snapshot, never a mutable provider URL.
                let snapshot = directory.appendingPathComponent(UUID().uuidString)
                let byteCount = try MediaFileIO.copyBounded(source: source, to: snapshot)
                let (imageSource, info) = try validatedSource(at: snapshot, byteCount: byteCount)
                try Task.checkCancellation()
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: MediaLimits.derivativeLongEdge,
                    kCGImageSourceShouldCacheImmediately: true,
                    kCGImageSourceShouldAllowFloat: false
                ]
                guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary),
                      CGImageSourceGetStatusAtIndex(imageSource, 0) == .statusComplete,
                      thumbnail.width > 0, thumbnail.height > 0,
                      max(thumbnail.width, thumbnail.height) <= MediaLimits.derivativeLongEdge else {
                    throw MediaImportError.invalidImage
                }
                let staged = directory.appendingPathComponent(UUID().uuidString)
                try writeJPEG(try opaqueSRGB(thumbnail), to: staged)
                try MediaFileIO.publish(staged, to: derivative)
                return info
            }
        }
    }

    static func validatedSource(at url: URL, byteCount: Int64) throws -> (CGImageSource, ImageInfo) {
        guard byteCount > 0 else { throw MediaImportError.invalidImage }
        guard byteCount <= MediaLimits.maximumSourceBytes else { throw MediaImportError.sourceTooLarge }
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options),
              let type = CGImageSourceGetType(source) as String? else { throw MediaImportError.invalidImage }
        guard [UTType.jpeg.identifier, UTType.png.identifier, UTType.heic.identifier].contains(type),
              CGImageSourceGetCount(source) == 1 else { throw MediaImportError.unsupportedImage }
        guard CGImageSourceGetStatus(source) == .statusComplete,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, options) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else {
            throw MediaImportError.invalidImage
        }
        try MediaLimits.validateDimensions(width: width, height: height)
        if type == UTType.png.identifier {
            let container = CGImageSourceCopyProperties(source, options) as? [CFString: Any] ?? [:]
            for properties in [container, properties] {
                let png = properties[kCGImagePropertyPNGDictionary] as? [CFString: Any] ?? [:]
                if [kCGImagePropertyAPNGLoopCount, kCGImagePropertyAPNGDelayTime,
                    kCGImagePropertyAPNGUnclampedDelayTime, kCGImagePropertyAPNGFrameInfoArray]
                    .contains(where: { png[$0] != nil }) {
                    throw MediaImportError.unsupportedImage
                }
            }
        }
        return (source, ImageInfo(sourceBytes: byteCount, pixelWidth: width, pixelHeight: height))
    }

    static func writeJPEG(_ pixels: CGImage, orientation: UInt32 = 1, to url: URL) throws {
        try MediaFileIO.createProtectedFile(at: url)
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw MediaImportError.encodingFailed
        }
        // Add pixels, not an image source: no source EXIF, GPS, IPTC, or XMP is propagated.
        CGImageDestinationAddImage(destination, pixels, [
            kCGImageDestinationLossyCompressionQuality: 0.85,
            kCGImagePropertyOrientation: orientation
        ] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw MediaImportError.encodingFailed }
        try FileManager.default.setAttributes([
            .protectionKey: FileProtectionType.complete, .posixPermissions: 0o600
        ], ofItemAtPath: url.path)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let bytes = attributes[.size] as? NSNumber, bytes.int64Value > 0 else {
            throw MediaImportError.encodingFailed
        }
        guard bytes.int64Value <= MediaLimits.maximumSourceBytes else { throw MediaImportError.sourceTooLarge }
        try MediaFileIO.synchronize(at: url)
    }

    private static func opaqueSRGB(_ image: CGImage) throws -> CGImage {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { throw MediaImportError.encodingFailed }
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(bounds)
        context.draw(image, in: bounds)
        guard let raster = context.makeImage() else { throw MediaImportError.encodingFailed }
        return raster
    }
}
