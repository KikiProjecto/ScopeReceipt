import Foundation
import ScopeReceiptCore

@MainActor
enum ExportCoordinator {
    /// Parent UI can display this verbatim before presenting ActivitySheet.
    static let retentionNotice = "Prepared export files remain temporarily until the next app launch or job deletion. Shared copies are outside this app's control."

    static func preparePDF(
        version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, exportRoot: URL
    ) throws -> URL {
        let destination = try destination(for: version, extension: "pdf", exportRoot: exportRoot)
        try ReceiptPDFRenderer.render(version: version, notes: notes, mediaRoot: mediaRoot, to: destination)
        return destination
    }

    static func prepareJSON(
        version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, exportRoot: URL
    ) throws -> URL {
        let destination = try destination(for: version, extension: "json", exportRoot: exportRoot)
        let input = try ValidatedReceiptExport(version: version, notes: notes, mediaRoot: mediaRoot, exportedAt: Date())
        let data = try input.receipt.encoded()
        try ProtectedExportFile.publish(to: destination) { staging in
            // Atomicity is the outer exclusive rename, not a second unprotected temp file.
            try data.write(to: staging, options: .completeFileProtection)
        }
        return destination
    }

    static func jobDirectory(for jobID: UUID, exportRoot: URL) throws -> URL {
        guard exportRoot.isFileURL else { throw ReceiptExportError.invalidLocation }
        let root = exportRoot.standardizedFileURL
        let directory = root.appendingPathComponent(jobID.uuidString, isDirectory: true)
        // A tombstone removes this exact per-job directory. Reject links, including dangling ones.
        for url in [root, directory] {
            if let values = try existingValues(url) {
                guard values.isDirectory == true, values.isSymbolicLink != true else {
                    throw ReceiptExportError.invalidLocation
                }
            }
        }
        return directory
    }

    private static func existingValues(_ url: URL) throws -> URLResourceValues? {
        do {
            return try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
            && [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(error.code) {
            // Creation happens only after input preflight, in the protected publication helper.
            return nil
        }
    }

    private static func destination(for version: ScopeVersion, extension suffix: String, exportRoot: URL) throws -> URL {
        let directory = try jobDirectory(for: version.jobID, exportRoot: exportRoot)
        // No job reference, customer text, source filename or timestamp enters a filename.
        return directory.appendingPathComponent(UUID().uuidString).appendingPathExtension(suffix)
    }
}
