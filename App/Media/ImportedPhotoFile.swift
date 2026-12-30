import CoreTransferable
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ImportedPhotoFile: Transferable, Sendable {
    // An imported source, not a certified original. The caller removes this file after import.
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .jpeg) { received in
            try Self.importing(source: received.file)
        }
        FileRepresentation(importedContentType: .png) { received in
            try Self.importing(source: received.file)
        }
        FileRepresentation(importedContentType: .heic) { received in
            try Self.importing(source: received.file)
        }
    }

    static func importing(source: URL) throws -> ImportedPhotoFile {
        try autoreleasepool {
            try MediaFileIO.withStagingDirectory(in: FileManager.default.temporaryDirectory) { directory in
                let staged = directory.appendingPathComponent(UUID().uuidString)
                let byteCount = try MediaFileIO.copyBounded(source: source, to: staged)
                let (imageSource, _) = try ImageProcessor.validatedSource(at: staged, byteCount: byteCount)
                guard let identifier = CGImageSourceGetType(imageSource) as String?,
                      let fileExtension = UTType(identifier)?.preferredFilenameExtension else {
                    throw MediaImportError.unsupportedImage
                }
                let ownedURL = try MediaFileIO.publishTemporary(staged, extension: fileExtension)
                return Self(url: ownedURL)
            }
        }
    }
}
