import Foundation

/// Failures are surfaced to the caller; exports never silently drop text or a selected photo.
enum ReceiptExportError: LocalizedError {
    case invalidLocation
    case unsafeDerivative(UUID)
    case unreadableDerivative(UUID)
    case metadataBearingDerivative(UUID)
    case invalidNotes
    case contentLimit
    case pageLimit
    case layoutCannotProgress
    case destinationExists
    case protectionUnavailable
    case invalidOutput
    case cleanupFailed

    var errorDescription: String? {
        switch self {
        case .invalidLocation:
            "The export location is not an app-managed local directory. No export was prepared."
        case .unsafeDerivative(let id):
            "Selected photo \(id.uuidString) does not point to its own share derivative. Remove or re-import that photo."
        case .unreadableDerivative(let id):
            "Selected photo \(id.uuidString) is missing, unreadable or not a complete supported derivative. Unlock the device and retry, or re-import that photo."
        case .metadataBearingDerivative(let id):
            "Selected photo \(id.uuidString) is not a metadata-stripped share derivative. Re-import it before exporting."
        case .invalidNotes:
            "An operator-recorded reply note is invalid. Keep the local record and correct the note before exporting."
        case .contentLimit:
            "This receipt exceeds the export safety limit (six photos, 1,000 notes and 250,000 UTF-16 units). No text was truncated and no export was prepared."
        case .pageLimit:
            "This receipt exceeds the 256-page export safety limit. No partial receipt was prepared."
        case .layoutCannotProgress:
            "Some receipt content could not be laid out safely. No partial receipt was prepared."
        case .destinationExists:
            "An export already exists at this destination. The existing file was not replaced."
        case .protectionUnavailable:
            "Complete file protection could not be applied. Unlock the device and retry; protection was not weakened."
        case .invalidOutput:
            "The export was empty, invalid or larger than 64 MiB. No partial receipt was prepared."
        case .cleanupFailed:
            "Export preparation failed and its protected temporary file could not be removed. Retry cleanup on next launch; do not share temporary files."
        }
    }
}
