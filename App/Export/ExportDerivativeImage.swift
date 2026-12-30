import CoreGraphics
import Foundation
import ImageIO
import ScopeReceiptCore

/// Reads only the owned, already metadata-stripped JPEG derivative, never the imported source.
@MainActor
enum ExportDerivativeImage {
    static func url(for asset: MediaAsset, mediaRoot: URL) throws -> URL {
        guard mediaRoot.isFileURL else { throw ReceiptExportError.invalidLocation }
        let expected = "\(asset.jobID.uuidString)/\(asset.id.uuidString)/share.jpg"
        guard asset.derivativePath == expected, asset.derivativePath != asset.sourcePath else {
            throw ReceiptExportError.unsafeDerivative(asset.id)
        }
        let root = mediaRoot.standardizedFileURL
        let job = root.appendingPathComponent(asset.jobID.uuidString, isDirectory: true)
        let photo = job.appendingPathComponent(asset.id.uuidString, isDirectory: true)
        let url = photo.appendingPathComponent("share.jpg")
        // Reject symlinks at every app-owned component, including links that remain inside root.
        // Resolving the parent accommodates normal OS aliases such as /var -> /private/var.
        for component in [root, job, photo, url] {
            let values: URLResourceValues
            do {
                values = try component.resourceValues(forKeys: [.isSymbolicLinkKey])
            } catch {
                throw ReceiptExportError.unreadableDerivative(asset.id)
            }
            guard values.isSymbolicLink != true else { throw ReceiptExportError.unsafeDerivative(asset.id) }
        }
        let resolvedRoot = root.resolvingSymlinksInPath()
        let resolved = url.resolvingSymlinksInPath()
        guard resolved.path == resolvedRoot.appendingPathComponent(expected).path else {
            throw ReceiptExportError.unsafeDerivative(asset.id)
        }
        return resolved
    }

    /// File-based decoding bounds memory to one <=2,000 px derivative at a time.
    /// Decoding happens during preflight AND at use, so a later read failure aborts publication.
    static func load(at url: URL, assetID: UUID) throws -> CGImage {
        let values: URLResourceValues
        do {
            values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        } catch {
            throw ReceiptExportError.unreadableDerivative(assetID)
        }
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let bytes = values.fileSize, (1...20 * 1_024 * 1_024).contains(bytes),
              FileManager.default.isReadableFile(atPath: url.path),
              let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              CGImageSourceGetType(source) as String? == "public.jpeg",
              CGImageSourceGetCount(source) == 1,
              CGImageSourceGetStatus(source) == .statusComplete,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              (1...2_000).contains(width), (1...2_000).contains(height) else {
            throw ReceiptExportError.unreadableDerivative(assetID)
        }
        guard containsOnlyTechnicalMetadata(source: source, properties: properties),
              ((properties[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1) == 1 else {
            throw ReceiptExportError.metadataBearingDerivative(assetID)
        }
        guard let image = CGImageSourceCreateImageAtIndex(
            source, 0, [kCGImageSourceShouldCache: true, kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        ), CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
           image.width == width, image.height == height else {
            throw ReceiptExportError.unreadableDerivative(assetID)
        }
        return image
    }

    private static func containsOnlyTechnicalMetadata(source: CGImageSource, properties: [CFString: Any]) -> Bool {
        guard containsOnlyTechnicalMetadata(properties: properties) else { return false }
        if let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil),
           let rawTags = CGImageMetadataCopyTags(metadata) {
            guard let tags = rawTags as? [CGImageMetadataTag] else { return false }
            for tag in tags {
                guard let namespace = CGImageMetadataTagCopyNamespace(tag) as String?,
                      let name = CGImageMetadataTagCopyName(tag) as String?,
                      let value = CGImageMetadataTagCopyValue(tag) else { return false }
                guard DerivativeImageMetadataPolicy.allowsTag(namespace: namespace, name: name, value: value) else {
                    return false
                }
            }
        }
        return true
    }

    /// Bridges ImageIO's CFString-keyed property dictionaries (including nested TIFF/Exif) into the
    /// portable policy's String-keyed shape. Internal for native tests; not a public API.
    static func containsOnlyTechnicalMetadata(properties: [CFString: Any]) -> Bool {
        var normalized: [String: Any] = [:]
        for (key, value) in properties {
            let name = key as String
            if let nested = value as? [CFString: Any] {
                var fields: [String: Any] = [:]
                for (field, fieldValue) in nested { fields[field as String] = fieldValue }
                normalized[name] = fields
            } else if let nested = value as? [String: Any] {
                normalized[name] = nested
            } else {
                normalized[name] = value
            }
        }
        return DerivativeImageMetadataPolicy.allows(properties: normalized)
    }
}
