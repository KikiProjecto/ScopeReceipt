import Foundation
import ScopeReceiptCore

@MainActor
enum ImageExport {
    /// Returns individual JPEGs, never a directory/ZIP. They remain available until the
    /// parent's next-launch purge or per-job deletion, just like PDF and JSON exports.
    static func prepare(version: ScopeVersion, mediaFiles: MediaFileStore, exportRoot: URL) throws -> [URL] {
        let jobDirectory = try ExportCoordinator.jobDirectory(for: version.jobID, exportRoot: exportRoot)
        let input = try ValidatedReceiptExport(version: version, notes: [], mediaRoot: mediaFiles.root, exportedAt: Date())
        guard !version.photos.isEmpty else { return [] }
        let directory = jobDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        // The validated version has <=6 photos. Filenames describe selection order, not an
        // imported filename, customer identity or source path.
        let names = version.photos.indices.map { "photo-0\($0 + 1).jpg" }
        let results = names.map { directory.appendingPathComponent($0) }
        try ProtectedExportFile.publishDirectory(to: directory) { staging in
            for (index, photo) in version.photos.enumerated() {
                let destination = staging.appendingPathComponent(names[index])
                try copyBounded(from: input.derivativeURLs[index], to: destination)
                // Check the copied bytes too, before publishing any of this image set. Never
                // trust a derivative that became unreadable/changed after the initial preflight.
                try autoreleasepool { _ = try ExportDerivativeImage.load(at: destination, assetID: photo.id) }
            }
        }
        return results
    }

    private static func copyBounded(from source: URL, to destination: URL) throws {
        guard FileManager.default.createFile(
            atPath: destination.path, contents: nil, attributes: [.protectionKey: FileProtectionType.complete]
        ) else { throw ReceiptExportError.protectionUnavailable }
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var bytes = 0
        while let chunk = try input.read(upToCount: 65_536), !chunk.isEmpty {
            bytes += chunk.count
            guard bytes <= 20 * 1_024 * 1_024 else { throw ReceiptExportError.invalidOutput }
            try output.write(contentsOf: chunk)
        }
        guard bytes > 0 else { throw ReceiptExportError.invalidOutput }
        try output.synchronize()
        try output.close()
        try input.close()
    }
}
