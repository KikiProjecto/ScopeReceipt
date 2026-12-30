// Native iOS tests. NOT RUN on Linux: UIKit, PDFKit and an Apple SDK are required.
import Foundation
import ImageIO
import PDFKit
import ScopeReceiptCore
import Testing
import UIKit
@testable import ScopeReceipt

@MainActor
struct ReceiptPDFTests {
    @Test("Long words, emoji and unbroken text paginate without losing the end", arguments: PDFTextSample.allCases)
    func longTextPaginates(_ sample: PDFTextSample) throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        job.draft.baseline = "BASELINESTART " + sample.body + " BASELINEEND"
        job.draft.extraWork = String(repeating: "Extra work description.\n", count: 70) + " EXTRAWORKEND"
        job.draft.exclusions = String(repeating: "Excluded from original scope.\n", count: 60) + " EXCLUSIONSEND"
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })

        let url = try ExportCoordinator.preparePDF(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        let document = try #require(PDFDocument(url: url))
        #expect(document.pageCount > 1)
        #expect(document.pageCount <= 256)
        #expect(!document.isEncrypted)
        let text = extractedText(document)
        let compact = text.filter { !$0.isWhitespace }
        for marker in ["BASELINESTART", "BASELINEEND", "EXTRAWORKEND", "EXCLUSIONSEND", "Limitations"] {
            #expect(compact.contains(marker))
        }
        #expect(text.contains("USD 220.00"))
        #expect(text.contains("USD 265.00"))
        for index in 0..<document.pageCount {
            let page = try #require(document.page(at: index))
            #expect(page.bounds(for: .mediaBox).size == CGSize(width: 612, height: 792))
            #expect(page.string?.isEmpty == false)
        }
    }

    @Test("A missing second selected image fails PDF, direct PDF and JSON before publication")
    func missingSelectedImageFailsAllExports() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let first = try asset(jobID: job.id)
        let missing = try asset(jobID: job.id)
        job.media = [first, missing]
        job.draft.photos = [
            DraftPhoto(assetID: first.id, caption: "Readable first image"),
            DraftPhoto(assetID: missing.id, caption: "Missing selected image")
        ]
        try writeJPEG(for: first, under: files.media)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("An existing but undecodable selected derivative is not silently omitted")
    func corruptSelectedImageFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Corrupt selected image")]
        let url = files.media.appendingPathComponent(photo.derivativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("This is not an image.".utf8).write(to: url)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("A directory at the selected derivative path is not a readable image")
    func derivativeDirectoryFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Not a regular file")]
        try FileManager.default.createDirectory(
            at: files.media.appendingPathComponent(photo.derivativePath), withIntermediateDirectories: true
        )
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("Symlinked derivatives cannot escape the owned media hierarchy")
    func symlinkedDerivativeFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Symlink")]
        let real = files.root.appendingPathComponent("other.jpg")
        try writeJPEG(to: real)
        let link = files.media.appendingPathComponent(photo.derivativePath)
        try FileManager.default.createDirectory(at: link.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: real)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("Unsafe paths and using the imported source as a derivative are rejected")
    func unsafeDerivativePathsFail() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Selected")]
        try writeJPEG(for: photo, under: files.media)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        for path in ["../other.jpg", "/tmp/other.jpg", photo.sourcePath] {
            let malformed = try replacingDerivativePath(in: version, with: path)
            try expectAllExportsFail(version: malformed, files: files)
        }
    }

    @Test("GPS-bearing derivatives fail both export formats, rather than leaking metadata")
    func metadataBearingDerivativeFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Unsafe derivative")]
        try writeJPEG(for: photo, under: files.media, includeGPS: true)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("Only exact-version operator notes appear, with provenance, options and device times")
    func notesDoNotTransferBetweenVersions() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let first = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try job.recordReply(
            replyCode: first.replyCode, choice: .additionalWork, channel: .phone,
            note: "FIRSTVERSIONNOTE", now: deviceTime.addingTimeInterval(60)
        )
        job.draft.extraCharge = try Money(cents: 5_500)
        let second = try job.freeze(now: deviceTime.addingTimeInterval(120), assetExists: { _ in true })
        try job.recordReply(
            replyCode: second.replyCode, choice: .contactFirst, channel: .textMessage,
            note: "SECONDVERSIONNOTE", now: deviceTime.addingTimeInterval(180)
        )

        let pdf = try ExportCoordinator.preparePDF(
            version: first, notes: job.replyNotes, mediaRoot: files.media, exportRoot: files.exports
        )
        let text = extractedText(try #require(PDFDocument(url: pdf)))
        #expect(text.contains("FIRSTVERSIONNOTE"))
        #expect(!text.contains("SECONDVERSIONNOTE"))
        #expect(text.contains(first.id.uuidString))
        #expect(!text.contains(second.id.uuidString))
        #expect(text.contains("Operator-recorded. Not independently verified."))
        #expect(text.contains("2023-11-14T22:13:20.000Z"))
        #expect(text.contains("2023-11-14T22:14:20.000Z"))
        #expect(text.contains("device-reported"))
        #expect(text.contains("Exported"))
        #expect(text.contains("Choice A"))
        #expect(text.contains("Choice B"))
        #expect(text.contains("USD 220.00"))
        #expect(text.contains("USD 45.00"))
        #expect(text.contains("USD 265.00"))
        #expect(text.contains("30 minutes"))
        #expect(text.contains("contact"))
        #expect(!text.contains("Customer approved"))

        let json = try ExportCoordinator.prepareJSON(
            version: first, notes: job.replyNotes, mediaRoot: files.media, exportRoot: files.exports
        )
        let data = try Data(contentsOf: json)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["schemaVersion"] as? Int == 1)
        let jsonText = String(decoding: data, as: UTF8.self)
        #expect(jsonText.contains("FIRSTVERSIONNOTE"))
        #expect(!jsonText.contains("SECONDVERSIONNOTE"))
        #expect(jsonText.contains("Operator-recorded. Not independently verified."))
        #expect(jsonText.contains("not a restore"))
        // Verify that the adapter uses Core's schema, rather than inventing another JSON envelope.
        let core = try ReceiptExport(version: first, notes: job.replyNotes)
        var expected = try #require(JSONSerialization.jsonObject(with: core.encoded()) as? [String: Any])
        var actual = object
        expected.removeValue(forKey: "exportedAt")
        actual.removeValue(forKey: "exportedAt")
        #expect(NSDictionary(dictionary: actual).isEqual(to: expected))
    }

    @Test("A version with no reply has no invented customer decision")
    func noReplyIsExplicit() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let url = try ExportCoordinator.preparePDF(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        let text = extractedText(try #require(PDFDocument(url: url)))
        #expect(text.contains("No operator-recorded external reply notes for this version."))
        #expect(text.contains("Not independently verified."))
        #expect(text.contains("does not establish delivery"))
        #expect(text.contains("next app launch or job deletion"))
        #expect(!text.contains("Customer approved"))
    }

    @Test("Six selected photos produce a valid PDF, preserve order, and need no source bytes")
    func validPDFIncludesOnlySelectedPhotos() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let sizes = [CGSize(width: 480, height: 160), CGSize(width: 120, height: 360)]
        for index in 0..<6 {
            let photo = try asset(jobID: job.id)
            job.media.append(photo)
            job.draft.photos.append(DraftPhoto(assetID: photo.id, caption: "SELECTEDPHOTO\(index)"))
            try writeJPEG(for: photo, under: files.media, size: sizes[index % sizes.count])
            // Imported sources intentionally do not exist: only share derivatives may be read.
        }
        job.media.append(try asset(jobID: job.id)) // An unselected missing image must not be read.
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let url = try ExportCoordinator.preparePDF(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        let data = try Data(contentsOf: url)
        #expect(data.starts(with: Data("%PDF-".utf8)))
        let document = try #require(PDFDocument(url: url))
        #expect(document.pageCount > 1)
        let text = extractedText(document)
        var previous = text.startIndex
        for index in 0..<6 {
            let range = try #require(text.range(of: "SELECTEDPHOTO\(index)", range: previous..<text.endIndex))
            previous = range.upperBound
        }
        #expect(text.contains("2023-11-14T22:11:20.000Z"))
        let pdfSyntax = String(decoding: data, as: UTF8.self).filter { !$0.isWhitespace }
        #expect(pdfSyntax.components(separatedBy: "/Subtype/Image").count - 1 >= 6)
        let json = try ExportCoordinator.prepareJSON(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        #expect(FileManager.default.isReadableFile(atPath: json.path))
    }

    @Test("Portrait and landscape image layout is an aspect fit, not a stretch or crop")
    func photoAspectRatioIsPreserved() throws {
        let box = CGRect(x: 42, y: 100, width: 528, height: 320)
        for size in [CGSize(width: 480, height: 160), CGSize(width: 120, height: 360)] {
            let fitted = try ReceiptPDFRenderer.aspectFitRect(imageSize: size, in: box)
            #expect(abs(fitted.width / fitted.height - size.width / size.height) < 0.000_001)
            #expect(box.contains(fitted))
            #expect(fitted.width > 0 && fitted.height > 0)
        }
        #expect(throws: (any Error).self) {
            try ReceiptPDFRenderer.aspectFitRect(imageSize: .zero, in: box)
        }
    }

    @Test("Export filenames are UUID-only, protected complete and retained after preparation")
    func protectedUUIDExportsAreRetained() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        job.draft.reference = "../../private/customer-name"
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let pdf = try ExportCoordinator.preparePDF(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        let json = try ExportCoordinator.prepareJSON(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        for url in [pdf, json] {
            #expect(UUID(uuidString: url.deletingPathExtension().lastPathComponent) != nil)
            #expect(url.deletingLastPathComponent().standardizedFileURL == files.exports.appendingPathComponent(version.jobID.uuidString).standardizedFileURL)
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
            #expect(try Data(contentsOf: url).isEmpty == false)
        }
        #expect(pdf != json)
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path) == [version.jobID.uuidString])
        #expect(try FileManager.default.contentsOfDirectory(atPath: pdf.deletingLastPathComponent().path).count == 2)
    }

    @Test("A failed writer removes its partial output and never publishes it")
    func failedAtomicWriteLeavesNoPartial() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        let destination = files.exports.appendingPathComponent(UUID().uuidString + ".pdf")
        #expect(throws: ExportTestFailure.self) {
            try ProtectedExportFile.publish(to: destination) { staging in
                let attributes = try FileManager.default.attributesOfItem(atPath: staging.path)
                #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
                try Data("incomplete output".utf8).write(to: staging, options: .completeFileProtection)
                throw ExportTestFailure.interrupted
            }
        }
        #expect(!FileManager.default.fileExists(atPath: destination.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path).isEmpty)
    }

    @Test("PDF rendering never clobbers an existing prepared file")
    func existingDestinationIsPreserved() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let destination = files.exports.appendingPathComponent(UUID().uuidString + ".pdf")
        let previous = Data("already prepared".utf8)
        try previous.write(to: destination, options: .completeFileProtection)
        #expect(throws: (any Error).self) {
            try ReceiptPDFRenderer.render(version: version, notes: [], mediaRoot: files.media, to: destination)
        }
        #expect(try Data(contentsOf: destination) == previous)
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path).count == 1)
    }

    @Test("Export paths reject symlinked roots, job directories and publication parents")
    func symlinkedExportPathsAreRejected() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })

        let outside = files.root.appendingPathComponent("outside", isDirectory: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        let linkedRoot = files.root.appendingPathComponent("linked-exports", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: linkedRoot, withDestinationURL: files.exports)
        let danglingRoot = files.root.appendingPathComponent("dangling-exports", isDirectory: true)
        try FileManager.default.createSymbolicLink(
            at: danglingRoot,
            withDestinationURL: files.root.appendingPathComponent("missing-exports", isDirectory: true)
        )

        for root in [linkedRoot, danglingRoot] {
            expectInvalidLocation {
                _ = try ExportCoordinator.jobDirectory(for: version.jobID, exportRoot: root)
            }
            expectInvalidLocation {
                try ExportCoordinator.prepareJSON(
                    version: version, notes: [], mediaRoot: files.media, exportRoot: root
                )
            }
            expectInvalidLocation {
                try ExportCoordinator.preparePDF(
                    version: version, notes: [], mediaRoot: files.media, exportRoot: root
                )
            }
            expectInvalidLocation {
                _ = try ImageExport.prepare(
                    version: version, mediaFiles: MediaFileStore(root: files.media), exportRoot: root
                )
            }
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path).isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: outside.path).isEmpty)

        let outsideJob = outside.appendingPathComponent(version.jobID.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: outsideJob, withIntermediateDirectories: true)
        let linkedJob = files.exports.appendingPathComponent(version.jobID.uuidString, isDirectory: true)
        try FileManager.default.createSymbolicLink(at: linkedJob, withDestinationURL: outsideJob)
        expectInvalidLocation {
            try ExportCoordinator.prepareJSON(
                version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
            )
        }
        expectInvalidLocation {
            _ = try ImageExport.prepare(
                version: version, mediaFiles: MediaFileStore(root: files.media), exportRoot: files.exports
            )
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: outsideJob.path).isEmpty)

        try FileManager.default.removeItem(at: linkedJob)
        let missingJob = files.root.appendingPathComponent("missing-job", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: linkedJob, withDestinationURL: missingJob)
        expectInvalidLocation {
            _ = try ExportCoordinator.jobDirectory(for: version.jobID, exportRoot: files.exports)
        }
        #expect(!FileManager.default.fileExists(atPath: missingJob.path))

        let realParent = outside.appendingPathComponent("real-parent", isDirectory: true)
        try FileManager.default.createDirectory(at: realParent, withIntermediateDirectories: true)
        let linkedParent = files.root.appendingPathComponent("linked-parent", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: linkedParent, withDestinationURL: realParent)
        let missingParent = files.root.appendingPathComponent("missing-parent", isDirectory: true)
        let danglingParent = files.root.appendingPathComponent("dangling-parent", isDirectory: true)
        try FileManager.default.createSymbolicLink(at: danglingParent, withDestinationURL: missingParent)

        for parent in [linkedParent, danglingParent] {
            expectInvalidLocation {
                try ProtectedExportFile.publish(to: parent.appendingPathComponent("receipt.json")) { staging in
                    try Data("should not publish".utf8).write(to: staging, options: .completeFileProtection)
                }
            }
            expectInvalidLocation {
                try ProtectedExportFile.publishDirectory(
                    to: parent.appendingPathComponent("images", isDirectory: true)
                ) { staging in
                    try Data("should not publish".utf8).write(
                        to: staging.appendingPathComponent("photo-01.jpg"), options: .completeFileProtection
                    )
                }
            }
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: realParent.path).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: missingParent.path))

        let existingTarget = realParent.appendingPathComponent("existing.json")
        try Data("existing".utf8).write(to: existingTarget, options: .completeFileProtection)
        let linkedDestination = files.exports.appendingPathComponent("linked-destination.json")
        try FileManager.default.createSymbolicLink(at: linkedDestination, withDestinationURL: existingTarget)
        expectDestinationExists {
            try ProtectedExportFile.publish(to: linkedDestination) { staging in
                try Data("replacement".utf8).write(to: staging, options: .completeFileProtection)
            }
        }
        #expect(try Data(contentsOf: existingTarget) == Data("existing".utf8))
    }

    @Test("Excessive UTF-16 in one grapheme fails explicitly instead of exhausting pagination")
    func pathologicalGraphemeFailsWithoutPartial() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        job.draft.baseline = "A" + String(repeating: "\u{0301}", count: 250_001)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("Exceeding the PDF page bound removes the private partial PDF")
    func pageLimitLeavesNoPreparedPDF() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        for _ in 0..<20 {
            try job.recordReply(
                replyCode: version.replyCode, choice: .contactFirst, channel: .other,
                note: "Operator entry\n" + String(repeating: "line\n", count: 760), now: deviceTime
            )
        }
        do {
            _ = try ExportCoordinator.preparePDF(
                version: version, notes: job.replyNotes, mediaRoot: files.media, exportRoot: files.exports
            )
            Issue.record("Expected the bounded renderer to reject a receipt longer than 256 pages.")
        } catch ReceiptExportError.pageLimit {
            // Expected: a complete but private partial context must still be discarded.
        }
        let entries = FileManager.default.enumerator(at: files.exports, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? []
        let jobDirectory = files.exports.appendingPathComponent(job.id.uuidString).standardizedFileURL
        #expect(entries.allSatisfy { $0.standardizedFileURL == jobDirectory })
    }

    @Test("A selected derivative that is not readable fails every export")
    func unreadableDerivativeFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Unreadable")]
        try writeJPEG(for: photo, under: files.media)
        let derivative = files.media.appendingPathComponent(photo.derivativePath)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: derivative.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: derivative.path) }
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("An arbitrary private XMP field cannot be copied into an image-file export")
    func privateXMPDerivativeFails() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Private XMP")]
        let rasterURL = files.root.appendingPathComponent("raster.jpg")
        try writeJPEG(to: rasterURL)
        let source = try #require(CGImageSourceCreateWithURL(rasterURL as CFURL, nil))
        let raster = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let metadata = CGImageMetadataCreateMutable()
        try #require(CGImageMetadataRegisterNamespaceForPrefix(
            metadata, "urn:scopereceipt:private-test" as CFString, "srtest" as CFString, nil
        ))
        try #require(CGImageMetadataSetValueWithPath(
            metadata, nil, "srtest:PrivateMarker" as CFString, "DO-NOT-EXPORT" as CFString
        ))
        let derivative = files.media.appendingPathComponent(photo.derivativePath)
        try FileManager.default.createDirectory(at: derivative.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = try #require(CGImageDestinationCreateWithURL(derivative as CFURL, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImageAndMetadata(encoder, raster, metadata, nil)
        try #require(CGImageDestinationFinalize(encoder))
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        try expectAllExportsFail(version: version, files: files)
    }

    @Test("Derivative property gate rejects private dictionaries and accepts technical TIFF/Exif")
    func propertyGateEnforcesMetadataPolicy() {
        let gps: [CFString: Any] = [kCGImagePropertyGPSLatitude: 1.0]
        let make: [CFString: Any] = [kCGImagePropertyTIFFMake: "Acme Camera"]
        let technicalTIFF: [CFString: Any] = [
            kCGImagePropertyTIFFOrientation: 1,
            kCGImagePropertyTIFFXResolution: 72,
            kCGImagePropertyTIFFResolutionUnit: 2
        ]
        let technicalExif: [CFString: Any] = [
            kCGImagePropertyExifPixelXDimension: 480,
            kCGImagePropertyExifPixelYDimension: 160,
            kCGImagePropertyExifColorSpace: 1
        ]
        let rejected: [[CFString: Any]] = [
            [kCGImagePropertyGPSDictionary: gps],
            [kCGImagePropertyTIFFDictionary: make],
            [kCGImagePropertyMakerAppleDictionary: ["1": 1]],
            [kCGImagePropertyExifDictionary: [kCGImagePropertyExifUserComment: "private note"]]
        ]
        #expect(rejected.allSatisfy { !ExportDerivativeImage.containsOnlyTechnicalMetadata(properties: $0) })
        let technical: [CFString: Any] = [
            kCGImagePropertyPixelWidth: 480,
            kCGImagePropertyPixelHeight: 160,
            kCGImagePropertyTIFFDictionary: technicalTIFF,
            kCGImagePropertyExifDictionary: technicalExif
        ]
        #expect(ExportDerivativeImage.containsOnlyTechnicalMetadata(properties: technical))
        #expect(ExportDerivativeImage.containsOnlyTechnicalMetadata(properties: [:]))
    }

    @Test("A failed image-copy operation retains earlier completed exports")
    func failedExportRetainsEarlierPreparedFiles() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        let media = try MediaFileStore(root: files.media)
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Selected")]
        try writeJPEG(for: photo, under: files.media)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let prepared = try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports)
        let first = try #require(prepared.first)
        let bytes = try Data(contentsOf: first)
        try FileManager.default.removeItem(at: files.media.appendingPathComponent(photo.derivativePath))
        #expect(throws: (any Error).self) {
            try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports)
        }
        #expect(try Data(contentsOf: first) == bytes)
        let jobDirectory = first.deletingLastPathComponent().deletingLastPathComponent()
        #expect(try FileManager.default.contentsOfDirectory(atPath: jobDirectory.path).count == 1)
    }

    @Test("Image-file export copies only selected derivatives, in order, into a unique per-job directory")
    func selectedImageFilesAreCopiedInOrder() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        let media = try MediaFileStore(root: files.media)
        var job = try makeJob()
        let first = try asset(jobID: job.id)
        let second = try asset(jobID: job.id)
        let unselected = try asset(jobID: job.id)
        job.media = [first, second, unselected]
        job.draft.photos = [
            DraftPhoto(assetID: second.id, caption: "Second asset is selected first"),
            DraftPhoto(assetID: first.id, caption: "First asset is selected second")
        ]
        try writeJPEG(for: first, under: files.media, size: CGSize(width: 80, height: 40))
        try writeJPEG(for: second, under: files.media, size: CGSize(width: 40, height: 80))
        // No imported source exists, and the unselected derivative is absent.
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let urls = try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports)
        #expect(urls.map(\.lastPathComponent) == ["photo-01.jpg", "photo-02.jpg"])
        #expect(urls.count == 2)
        let directory = try #require(urls.first?.deletingLastPathComponent())
        #expect(UUID(uuidString: directory.lastPathComponent) != nil)
        #expect(directory.deletingLastPathComponent().lastPathComponent == job.id.uuidString)
        #expect(directory.deletingLastPathComponent().deletingLastPathComponent() == files.exports)
        #expect(try Data(contentsOf: urls[0]) == Data(contentsOf: files.media.appendingPathComponent(second.derivativePath)))
        #expect(try Data(contentsOf: urls[1]) == Data(contentsOf: files.media.appendingPathComponent(first.derivativePath)))
        for url in [directory] + urls {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted() == ["photo-01.jpg", "photo-02.jpg"])
        let again = try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports)
        #expect(again.first?.deletingLastPathComponent() != directory)
        #expect(FileManager.default.isReadableFile(atPath: urls[0].path))
    }

    @Test("Image-file export with no selected photos returns no files or empty share directory")
    func noSelectedImageFiles() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        let media = try MediaFileStore(root: files.media)
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        #expect(try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports).isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path).isEmpty)
    }

    @Test("Failed image-directory staging removes all copied files before publication")
    func failedImageDirectoryWriteLeavesNoPartial() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        let destination = files.exports.appendingPathComponent(UUID().uuidString, isDirectory: true)
        #expect(throws: ExportTestFailure.self) {
            try ProtectedExportFile.publishDirectory(to: destination) { staging in
                try Data("first copy".utf8).write(
                    to: staging.appendingPathComponent("photo-01.jpg"), options: .completeFileProtection
                )
                throw ExportTestFailure.interrupted
            }
        }
        #expect(!FileManager.default.fileExists(atPath: destination.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: files.exports.path).isEmpty)
    }

    @Test("Media processor derivatives with technical orientation metadata are exportable")
    func processedDerivativeIsCompatible() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let photo = try asset(jobID: job.id)
        job.media = [photo]
        job.draft.photos = [DraftPhoto(assetID: photo.id, caption: "Processed derivative")]
        let source = files.media.appendingPathComponent(photo.sourcePath)
        let derivative = files.media.appendingPathComponent(photo.derivativePath)
        try FileManager.default.createDirectory(at: source.deletingLastPathComponent(), withIntermediateDirectories: true)
        try writeJPEG(to: source, includeGPS: true)
        _ = try ImageProcessor.process(source: source, derivative: derivative)
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        _ = try ExportCoordinator.preparePDF(version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports)
        _ = try ExportCoordinator.prepareJSON(version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports)
        let urls = try ImageExport.prepare(version: version, mediaFiles: MediaFileStore(root: files.media), exportRoot: files.exports)
        #expect(urls.count == 1)
    }

    @Test("Share completion/cancellation is idempotent and never deletes prepared files")
    func activityCompletionRetainsPreparedFiles() throws {
        let files = try ExportTestFiles()
        defer { files.remove() }
        var job = try makeJob()
        let version = try job.freeze(now: deviceTime, assetExists: { _ in true })
        let prepared = try ExportCoordinator.prepareJSON(
            version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
        )
        var completions = 0
        let coordinator = ActivitySheet.Coordinator { completions += 1 }
        coordinator.finish()
        coordinator.finish()
        let controller = UIActivityViewController(activityItems: [prepared], applicationActivities: nil)
        ActivitySheet.dismantleUIViewController(controller, coordinator: coordinator)
        #expect(completions == 1)
        #expect(FileManager.default.isReadableFile(atPath: prepared.path))
        #expect(job.replyNotes.isEmpty)
    }

    private var deviceTime: Date { Date(timeIntervalSince1970: 1_700_000_000) }

    private func makeJob() throws -> JobRecord {
        var job = JobRecord(now: deviceTime)
        job.draft.reference = "SYNTHETIC-027"
        job.draft.customerName = "Sample customer"
        job.draft.baseline = "Move-out clean; oven interior is not included."
        job.draft.unexpectedCondition = "Unexpected oven buildup."
        job.draft.extraWork = "Clean the oven interior."
        job.draft.exclusions = "Oven interior remains excluded."
        job.draft.originalQuote = try Money(cents: 22_000)
        job.draft.extraCharge = try Money(cents: 4_500)
        job.draft.extraMinutes = 30
        return job
    }

    private func asset(jobID: UUID) throws -> MediaAsset {
        let id = UUID()
        // Use only the public Codable contract: no dependency on a synthesized memberwise initializer.
        return try JSONDecoder().decode(MediaAsset.self, from: JSONSerialization.data(withJSONObject: [
            "id": id.uuidString, "jobID": jobID.uuidString, "origin": "files",
            "sourcePath": "\(jobID.uuidString)/\(id.uuidString)/source",
            "derivativePath": "\(jobID.uuidString)/\(id.uuidString)/share.jpg",
            "importedAt": deviceTime.addingTimeInterval(-120).timeIntervalSinceReferenceDate,
            "sourceBytes": 1024, "pixelWidth": 480, "pixelHeight": 160
        ]))
    }

    private func replacingDerivativePath(in version: ScopeVersion, with path: String) throws -> ScopeVersion {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(version)) as? [String: Any])
        var photos = try #require(object["photos"] as? [[String: Any]])
        var metadata = try #require(photos[0]["asset"] as? [String: Any])
        metadata["derivativePath"] = path
        photos[0]["asset"] = metadata
        object["photos"] = photos
        return try JSONDecoder().decode(ScopeVersion.self, from: JSONSerialization.data(withJSONObject: object))
    }

    private func writeJPEG(
        for photo: MediaAsset, under root: URL,
        size: CGSize = CGSize(width: 480, height: 160), includeGPS: Bool = false
    ) throws {
        let url = root.appendingPathComponent(photo.derivativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try writeJPEG(to: url, size: size, includeGPS: includeGPS)
    }

    private func writeJPEG(
        to url: URL, size: CGSize = CGSize(width: 480, height: 160), includeGPS: Bool = false
    ) throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: size.width / 2, height: size.height))
        }
        let raster = try #require(image.cgImage)
        let encoder = try #require(CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil))
        var properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: 0.8]
        if includeGPS {
            properties[kCGImagePropertyGPSDictionary] = [
                kCGImagePropertyGPSLatitude: 1.0, kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 2.0, kCGImagePropertyGPSLongitudeRef: "E"
            ]
        }
        CGImageDestinationAddImage(encoder, raster, properties as CFDictionary)
        #expect(CGImageDestinationFinalize(encoder))
    }

    private func extractedText(_ document: PDFDocument) -> String {
        (0..<document.pageCount).compactMap { document.page(at: $0)?.string }.joined(separator: "\n")
    }

    private func expectInvalidLocation(_ body: () throws -> Void) {
        do {
            try body()
            Issue.record("Expected ReceiptExportError.invalidLocation.")
        } catch ReceiptExportError.invalidLocation {
            // Expected: export never writes through a symlinked location.
        } catch {
            Issue.record("Expected ReceiptExportError.invalidLocation, received \(error).")
        }
    }

    private func expectDestinationExists(_ body: () throws -> Void) {
        do {
            try body()
            Issue.record("Expected ReceiptExportError.destinationExists.")
        } catch ReceiptExportError.destinationExists {
            // Expected: existing destinations, including symlinks, are never replaced.
        } catch {
            Issue.record("Expected ReceiptExportError.destinationExists, received \(error).")
        }
    }

    private func expectAllExportsFail(version: ScopeVersion, files: ExportTestFiles) throws {
        #expect(throws: (any Error).self) {
            try ExportCoordinator.preparePDF(
                version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
            )
        }
        #expect(throws: (any Error).self) {
            try ExportCoordinator.prepareJSON(
                version: version, notes: [], mediaRoot: files.media, exportRoot: files.exports
            )
        }
        let media = try MediaFileStore(root: files.media)
        #expect(throws: (any Error).self) {
            try ImageExport.prepare(version: version, mediaFiles: media, exportRoot: files.exports)
        }
        let direct = files.exports.appendingPathComponent(UUID().uuidString + ".pdf")
        #expect(throws: (any Error).self) {
            try ReceiptPDFRenderer.render(version: version, notes: [], mediaRoot: files.media, to: direct)
        }
        let entries = FileManager.default.enumerator(at: files.exports, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? []
        let jobDirectory = files.exports.appendingPathComponent(version.jobID.uuidString).standardizedFileURL
        #expect(entries.allSatisfy { $0.standardizedFileURL == jobDirectory })
    }
}

enum PDFTextSample: CaseIterable, Sendable {
    case words, emoji, unbroken

    var body: String {
        switch self {
        case .words: String(repeating: "Long scope text café 漢字. ", count: 145)
        case .emoji: String(repeating: "👩🏽‍🔧🧽🏠", count: 950)
        case .unbroken: String(repeating: "W", count: 3_900)
        }
    }
}

private enum ExportTestFailure: Error { case interrupted }

private struct ExportTestFiles {
    let root: URL
    let media: URL
    let exports: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            .resolvingSymlinksInPath()
        media = root.appendingPathComponent("media", isDirectory: true)
        exports = root.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: media, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: exports, withIntermediateDirectories: true)
    }

    func remove() { try? FileManager.default.removeItem(at: root) }
}
