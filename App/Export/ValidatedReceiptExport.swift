import Foundation
import ScopeReceiptCore

@MainActor
struct ValidatedReceiptExport {
    let receipt: ReceiptExport
    let derivativeURLs: [URL]

    init(version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, exportedAt: Date) throws {
        let exactNotes = notes.filter { $0.versionID == version.id }
        guard version.photos.count <= 6, exactNotes.count <= 1_000 else {
            throw ReceiptExportError.contentLimit
        }
        // Grapheme limits alone do not bound combining marks/ZWJ sequences. Bound UTF-16
        // before creating attributed strings, serializing JSON or decoding any image.
        var remaining = 250_000
        let content = version.content
        let text = [content.reference, content.customerName, content.baseline, content.unexpectedCondition,
                    content.extraWork, content.exclusions] + version.photos.map(\.caption) + exactNotes.map(\.note)
        for value in text {
            let count = value.utf16.prefix(remaining + 1).count
            guard count <= remaining else { throw ReceiptExportError.contentLimit }
            remaining -= count
        }
        var noteIDs = Set<UUID>()
        for note in exactNotes {
            guard noteIDs.insert(note.id).inserted, note.recordedAt.timeIntervalSince1970.isFinite,
                  !note.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  note.note.count <= 4_000 else {
                throw ReceiptExportError.invalidNotes
            }
        }
        // Core owns money, immutable snapshot validation, exact-version filtering and schema 1.
        receipt = try ReceiptExport(version: version, notes: exactNotes, exportedAt: exportedAt)
        derivativeURLs = try version.photos.map { try ExportDerivativeImage.url(for: $0.asset, mediaRoot: mediaRoot) }
        // Preflight EVERY selection before creating any output/staging file. Do not retain all rasters.
        for (photo, url) in zip(version.photos, derivativeURLs) {
            try autoreleasepool { _ = try ExportDerivativeImage.load(at: url, assetID: photo.id) }
        }
    }
}
