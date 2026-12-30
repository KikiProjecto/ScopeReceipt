import CoreGraphics
import CoreTransferable
import Foundation
import ImageIO
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import ScopeReceipt

struct MediaTests {
    @Test(arguments: [UTType.jpeg.identifier, UTType.png.identifier, UTType.heic.identifier])
    func supportedStillImagesBecomeBoundedJPEG(typeIdentifier: String) throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("input")
            let derivative = directory.appendingPathComponent("output.jpg")
            try writeImage(to: source, type: typeIdentifier, width: 2_400, height: 1_200)
            let before = try boundedBytes(at: source)

            let info = try ImageProcessor.process(source: source, derivative: derivative)
            let output = try imageSource(at: derivative)
            let pixels = try #require(CGImageSourceCreateImageAtIndex(output, 0, nil))
            #expect(info.sourceBytes == Int64(before.count))
            #expect(info.pixelWidth == 2_400 && info.pixelHeight == 1_200)
            #expect(CGImageSourceGetType(output) as String? == UTType.jpeg.identifier)
            #expect(CGImageSourceGetCount(output) == 1)
            #expect(pixels.width == 2_000 && pixels.height == 1_000)
            #expect(try boundedBytes(at: source) == before)
            let protection = try FileManager.default.attributesOfItem(atPath: derivative.path)[.protectionKey]
            #expect(protection as? FileProtectionType == .complete)
            #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).count == 2)
        }
    }

    @Test(arguments: Array(1...8))
    func orientationIsBakedIntoPixels(orientation: Int) throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("oriented.jpg")
            let derivative = directory.appendingPathComponent("upright.jpg")
            try writeImage(to: source, properties: [kCGImagePropertyOrientation: orientation])
            _ = try ImageProcessor.process(source: source, derivative: derivative)
            let output = try imageSource(at: derivative)
            let image = try #require(CGImageSourceCreateImageAtIndex(output, 0, nil))
            #expect(image.width == (orientation >= 5 ? 40 : 80))
            #expect(image.height == (orientation >= 5 ? 80 : 40))
            let properties = try #require(CGImageSourceCopyPropertiesAtIndex(output, 0, nil) as? [CFString: Any])
            #expect((properties[kCGImagePropertyOrientation] as? Int ?? 1) == 1)

            // The fixture has red/green/blue/yellow quadrants in storage order.
            let expectedTopLeft = [0, 1, 3, 2, 0, 2, 3, 1][orientation - 1]
            #expect(try topLeftQuadrant(of: image) == expectedTopLeft)
        }
    }

    @Test func derivativeDoesNotCopyPrivateMetadata() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("private.jpg")
            let derivative = directory.appendingPathComponent("share.jpg")
            let marker = "ScopeReceipt-private-fixture"
            try writeImage(to: source, properties: [
                kCGImagePropertyGPSDictionary: [
                    kCGImagePropertyGPSLatitude: 37.3317,
                    kCGImagePropertyGPSLatitudeRef: "N",
                    kCGImagePropertyGPSLongitude: 122.0301,
                    kCGImagePropertyGPSLongitudeRef: "W"
                ],
                kCGImagePropertyExifDictionary: [
                    kCGImagePropertyExifDateTimeOriginal: "2026:12:23 10:00:00",
                    kCGImagePropertyExifUserComment: marker,
                    kCGImagePropertyExifBodySerialNumber: marker
                ],
                kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFArtist: marker],
                kCGImagePropertyIPTCDictionary: [kCGImagePropertyIPTCCaptionAbstract: marker]
            ])
            let input = try imageSource(at: source)
            let inputProperties = try #require(CGImageSourceCopyPropertiesAtIndex(input, 0, nil) as? [CFString: Any])
            #expect(inputProperties[kCGImagePropertyGPSDictionary] != nil)
            let inputEXIF = try #require(inputProperties[kCGImagePropertyExifDictionary] as? [CFString: Any])
            #expect(inputEXIF[kCGImagePropertyExifDateTimeOriginal] != nil)

            _ = try ImageProcessor.process(source: source, derivative: derivative)
            let output = try imageSource(at: derivative)
            let properties = try #require(CGImageSourceCopyPropertiesAtIndex(output, 0, nil) as? [CFString: Any])
            #expect(properties[kCGImagePropertyGPSDictionary] == nil)
            let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
            #expect(exif[kCGImagePropertyExifDateTimeOriginal] == nil)
            #expect(exif[kCGImagePropertyExifUserComment] == nil)
            #expect(exif[kCGImagePropertyExifBodySerialNumber] == nil)
            #expect(!String(describing: properties).contains(marker))
            if let metadata = CGImageSourceCopyMetadataAtIndex(output, 0, nil) {
                let xmp = CGImageMetadataCreateXMPData(metadata, nil) as Data?
                #expect(!String(decoding: xmp ?? Data(), as: UTF8.self).contains(marker))
            }
        }
    }

    @Test func arbitraryXMPIsNotCarriedIntoDerivative() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("xmp.jpg")
            let derivative = directory.appendingPathComponent("share.jpg")
            let marker = "ScopeReceipt-private-XMP"
            let metadata = CGImageMetadataCreateMutable()
            try #require(CGImageMetadataRegisterNamespaceForPrefix(
                metadata, "urn:scopereceipt:synthetic-test" as CFString, "srtest" as CFString, nil
            ))
            try #require(CGImageMetadataSetValueWithPath(metadata, nil, "srtest:PrivateMarker" as CFString, marker as CFString))
            let destination = try #require(CGImageDestinationCreateWithURL(source as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
            CGImageDestinationAddImageAndMetadata(destination, try fixtureImage(width: 80, height: 40), metadata, nil)
            try #require(CGImageDestinationFinalize(destination))
            let inputMetadata = try #require(CGImageSourceCopyMetadataAtIndex(try imageSource(at: source), 0, nil))
            let inputXMP = try #require(CGImageMetadataCreateXMPData(inputMetadata, nil) as Data?)
            #expect(String(decoding: inputXMP, as: UTF8.self).contains(marker))

            _ = try ImageProcessor.process(source: source, derivative: derivative)
            if let outputMetadata = CGImageSourceCopyMetadataAtIndex(try imageSource(at: derivative), 0, nil) {
                let outputXMP = CGImageMetadataCreateXMPData(outputMetadata, nil) as Data? ?? Data()
                #expect(!String(decoding: outputXMP, as: UTF8.self).contains(marker))
            }
        }
    }

    @Test func sizeLimitIsInclusiveAndOversizeLeavesNoDerivative() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("source.jpg")
            let derivative = directory.appendingPathComponent("output.jpg")
            try writeImage(to: source)
            let handle = try FileHandle(forWritingTo: source)
            try handle.truncate(atOffset: 20 * 1_024 * 1_024)
            try handle.close()
            #expect(try ImageProcessor.process(source: source, derivative: derivative).sourceBytes == 20 * 1_024 * 1_024)
            try FileManager.default.removeItem(at: derivative)
            let oversized = try FileHandle(forWritingTo: source)
            try oversized.truncate(atOffset: 20 * 1_024 * 1_024 + 1)
            try oversized.close()

            #expect(throws: MediaImportError.sourceTooLarge) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(!FileManager.default.fileExists(atPath: derivative.path))
            #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["source.jpg"])
        }
    }

    @Test func pixelPreflightRejectsOversizeHeaderBeforeDecode() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("large.jpg")
            let derivative = directory.appendingPathComponent("output.jpg")
            try writeImage(to: source)
            var bytes = try boundedBytes(at: source)
            let marker = try #require(bytes.indices.dropLast().first { index in
                bytes[index] == 0xFF && (bytes[index + 1] == 0xC0 || bytes[index + 1] == 0xC2)
            })
            bytes[marker + 5] = 0x13 // height 5,001
            bytes[marker + 6] = 0x89
            bytes[marker + 7] = 0x1F // width 8,000
            bytes[marker + 8] = 0x40
            try bytes.write(to: source)
            #expect(throws: MediaImportError.pixelLimitExceeded) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(!FileManager.default.fileExists(atPath: derivative.path))
        }
    }

    @Test func dimensionArithmeticDoesNotOverflow() throws {
        try MediaLimits.validateDimensions(width: 8_000, height: 5_000)
        #expect(throws: MediaImportError.pixelLimitExceeded) {
            try MediaLimits.validateDimensions(width: Int.max, height: Int.max)
        }
        #expect(throws: MediaImportError.invalidImage) {
            try MediaLimits.validateDimensions(width: 0, height: 1)
        }
    }

    @Test(arguments: [UTType.gif.identifier, UTType.tiff.identifier])
    func fileExtensionCannotDisguiseUnsupportedBytes(typeIdentifier: String) throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("disguised.jpg")
            let derivative = directory.appendingPathComponent("output.jpg")
            try writeImage(to: source, type: typeIdentifier)
            #expect(throws: MediaImportError.unsupportedImage) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(!FileManager.default.fileExists(atPath: derivative.path))
        }
    }

    @Test func animatedPNGIsRejected() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("animation.png")
            let derivative = directory.appendingPathComponent("output.jpg")
            let destination = try #require(CGImageDestinationCreateWithURL(source as CFURL, UTType.png.identifier as CFString, 2, nil))
            CGImageDestinationSetProperties(destination, [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGLoopCount: 0]] as CFDictionary)
            for _ in 0..<2 {
                CGImageDestinationAddImage(destination, try fixtureImage(width: 80, height: 40), [
                    kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGDelayTime: 0.1]
                ] as CFDictionary)
            }
            try #require(CGImageDestinationFinalize(destination))
            #expect(throws: MediaImportError.unsupportedImage) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(!FileManager.default.fileExists(atPath: derivative.path))
        }
    }

    @Test(arguments: [Data(), Data("not an image".utf8), Data([0xFF, 0xD8, 0xFF])])
    func corruptInputsLeaveNoPartialFiles(bytes: Data) throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("corrupt.jpg")
            let derivative = directory.appendingPathComponent("output.jpg")
            try bytes.write(to: source)
            #expect(throws: (any Error).self) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["corrupt.jpg"])
        }
    }

    @Test func existingDestinationAndSourceAreNeverOverwritten() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("source.jpg")
            let derivative = directory.appendingPathComponent("existing.jpg")
            try writeImage(to: source)
            let sentinel = Data("keep this file".utf8)
            try sentinel.write(to: derivative)
            #expect(throws: MediaImportError.destinationExists) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(try boundedBytes(at: derivative) == sentinel)
            let before = try boundedBytes(at: source)
            #expect(throws: MediaImportError.destinationExists) {
                try ImageProcessor.process(source: source, derivative: source)
            }
            #expect(try boundedBytes(at: source) == before)
        }
    }

    @Test func symbolicLinksAreNotFollowed() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("source.jpg")
            let linkedSource = directory.appendingPathComponent("linked.jpg")
            let derivative = directory.appendingPathComponent("output.jpg")
            try writeImage(to: source)
            try FileManager.default.createSymbolicLink(at: linkedSource, withDestinationURL: source)
            #expect(throws: (any Error).self) {
                try ImageProcessor.process(source: linkedSource, derivative: derivative)
            }
            let missing = directory.appendingPathComponent("missing.jpg")
            try FileManager.default.createSymbolicLink(at: derivative, withDestinationURL: missing)
            #expect(throws: MediaImportError.destinationExists) {
                try ImageProcessor.process(source: source, derivative: derivative)
            }
            #expect(try FileManager.default.destinationOfSymbolicLink(atPath: derivative.path) == missing.path)
            #expect(!FileManager.default.fileExists(atPath: missing.path))
        }
    }

    @Test func destinationAppearingDuringProcessingIsNotReplaced() throws {
        try withDirectory { directory in
            let staged = directory.appendingPathComponent("staged.jpg")
            let destination = directory.appendingPathComponent("output.jpg")
            try writeImage(to: staged)
            try MediaFileIO.requireAbsent(destination)
            let sentinel = Data("another import won".utf8)
            try sentinel.write(to: destination)
            #expect(throws: MediaImportError.destinationExists) {
                try MediaFileIO.publish(staged, to: destination)
            }
            #expect(try boundedBytes(at: destination) == sentinel)
        }
    }

    @Test func nonFileURLsAndDirectoriesAreRejected() throws {
        try withDirectory { directory in
            let output = directory.appendingPathComponent("output.jpg")
            #expect(throws: (any Error).self) {
                try ImageProcessor.process(source: directory, derivative: output)
            }
            let remote = try #require(URL(string: "https://example.invalid/never-requested.jpg"))
            #expect(throws: MediaImportError.invalidFile) {
                try ImageProcessor.process(source: remote, derivative: output)
            }
            #expect(!FileManager.default.fileExists(atPath: output.path))
        }
    }

    @Test func receivedFileIsAnIndependentValidatedTemporaryCopy() throws {
        try withDirectory { directory in
            let providerFile = directory.appendingPathComponent("provider.png")
            try writeImage(to: providerFile, type: UTType.png.identifier)
            let before = try boundedBytes(at: providerFile)
            let imported = try ImportedPhotoFile.importing(source: providerFile)
            defer { try? FileManager.default.removeItem(at: imported.url) }
            try FileManager.default.removeItem(at: providerFile)
            #expect(imported.url != providerFile)
            #expect(try boundedBytes(at: imported.url) == before)
            let attributes = try FileManager.default.attributesOfItem(atPath: imported.url.path)
            #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
            #expect(UUID(uuidString: imported.url.deletingPathExtension().lastPathComponent) != nil)
        }
    }

    @MainActor @Test func cameraCancellationCompletesOnlyOnce() throws {
        var results: [Result<URL, any Error>] = []
        let coordinator = CameraPicker.Coordinator(completion: { results.append($0) })
        let picker = UIImagePickerController()
        coordinator.imagePickerControllerDidCancel(picker)
        coordinator.imagePickerControllerDidCancel(picker)
        try #require(results.count == 1)
        guard case .failure(let error) = results[0] else {
            Issue.record("Cancellation must not report a captured image")
            return
        }
        #expect(error as? MediaImportError == .cancelled)
    }

    @MainActor @Test func cameraUsesProvidedFileBytesWithoutReencoding() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("camera.heic")
            try writeImage(to: source, type: UTType.heic.identifier)
            let before = try boundedBytes(at: source)
            var result: Result<URL, any Error>?
            let coordinator = CameraPicker.Coordinator(completion: { result = $0 })
            coordinator.imagePickerController(UIImagePickerController(), didFinishPickingMediaWithInfo: [
                .mediaType: UTType.image.identifier, .imageURL: source
            ])
            let captured = try #require(result).get()
            defer { try? FileManager.default.removeItem(at: captured) }
            #expect(try boundedBytes(at: captured) == before)
            #expect(captured != source)
        }
    }

    @MainActor @Test func cameraRejectsAnInvalidProvidedFileInsteadOfFallingBack() throws {
        try withDirectory { directory in
            let source = directory.appendingPathComponent("invalid.jpg")
            try Data("not an image".utf8).write(to: source)
            var result: Result<URL, any Error>?
            let coordinator = CameraPicker.Coordinator(completion: { result = $0 })
            coordinator.imagePickerController(UIImagePickerController(), didFinishPickingMediaWithInfo: [
                .mediaType: UTType.image.identifier, .imageURL: source,
                .originalImage: UIImage(cgImage: try fixtureImage(width: 80, height: 40))
            ])
            #expect(throws: (any Error).self) { try #require(result).get() }
        }
    }

    @MainActor @Test func cameraFallbackIsExplicitlyGeneratedJPEG() throws {
        let image = UIImage(cgImage: try fixtureImage(width: 80, height: 40), scale: 1, orientation: .right)
        let source = try CameraPicker.generatedImportedSource(from: image)
        defer { try? FileManager.default.removeItem(at: source) }
        let captured = try imageSource(at: source)
        #expect(CGImageSourceGetType(captured) as String? == UTType.jpeg.identifier)
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(captured, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyOrientation] as? Int == 6)
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    }

    private func withDirectory(_ body: (URL) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        try body(directory)
    }

    private func boundedBytes(at url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let bytes = try #require(handle.read(upToCount: 20 * 1_024 * 1_024 + 1))
        try #require(bytes.count <= 20 * 1_024 * 1_024)
        return bytes
    }

    private func imageSource(at url: URL) throws -> CGImageSource {
        try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    }

    private func writeImage(
        to url: URL, type: String = UTType.jpeg.identifier,
        width: Int = 80, height: Int = 40, properties: [CFString: Any] = [:]
    ) throws {
        let destination = try #require(CGImageDestinationCreateWithURL(url as CFURL, type as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try fixtureImage(width: width, height: height), properties as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))
    }

    private func fixtureImage(width: Int, height: Int) throws -> CGImage {
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        let colors: [[UInt8]] = [[255, 0, 0], [0, 255, 0], [0, 0, 255], [255, 255, 0]]
        for row in 0..<height {
            for column in 0..<width {
                let quadrant = (row >= height / 2 ? 2 : 0) + (column >= width / 2 ? 1 : 0)
                for channel in 0..<3 {
                    pixels[(row * width + column) * 4 + channel] = colors[quadrant][channel]
                }
            }
        }
        let provider = try #require(CGDataProvider(data: Data(pixels) as CFData))
        return try #require(CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        ))
    }

    private func topLeftQuadrant(of image: CGImage) throws -> Int {
        var pixel = [UInt8](repeating: 0, count: 4)
        let sample = try #require(image.cropping(to: CGRect(x: image.width / 4, y: image.height / 4, width: 1, height: 1)))
        try pixel.withUnsafeMutableBytes { storage in
            let context = try #require(CGContext(
                data: storage.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        if pixel[0] > 180 && pixel[1] > 180 { return 3 }
        if pixel[0] > 180 { return 0 }
        if pixel[1] > 180 { return 1 }
        return 2
    }
}
