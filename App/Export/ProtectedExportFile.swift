import Darwin
import Foundation

@MainActor
enum ProtectedExportFile {
    private static let maximumOutputBytes = 64 * 1_024 * 1_024

    static func publish(to destination: URL, write: (URL) throws -> Void) throws {
        try publish(to: destination, isDirectory: false, write: write)
    }

    static func publishDirectory(to destination: URL, write: (URL) throws -> Void) throws {
        try publish(to: destination, isDirectory: true, write: write)
    }

    /// A same-parent exclusive rename publishes a completed file or image set atomically.
    /// Staging stays protected and private; nothing potentially failing follows publication.
    private static func publish(to destination: URL, isDirectory: Bool, write: (URL) throws -> Void) throws {
        guard destination.isFileURL, isDirectory || !destination.hasDirectoryPath else {
            throw ReceiptExportError.invalidLocation
        }
        let manager = FileManager.default
        let directory = destination.deletingLastPathComponent()
        // Validate before creating anything so a dangling link cannot redirect directory creation.
        if let existing = try existingValues(directory) {
            guard existing.isDirectory == true, existing.isSymbolicLink != true else {
                throw ReceiptExportError.invalidLocation
            }
        } else {
            try manager.createDirectory(
                at: directory, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
        }
        let directoryValues = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard directoryValues.isDirectory == true, directoryValues.isSymbolicLink != true else {
            throw ReceiptExportError.invalidLocation
        }
        try protect(directory)
        guard (try? destination.resourceValues(forKeys: [.isSymbolicLinkKey])) == nil else {
            throw ReceiptExportError.destinationExists
        }

        let staging = directory.appendingPathComponent(".\(UUID().uuidString).partial", isDirectory: isDirectory)
        do {
            if isDirectory {
                try manager.createDirectory(
                    at: staging, withIntermediateDirectories: false,
                    attributes: [.protectionKey: FileProtectionType.complete]
                )
            } else {
                guard manager.createFile(
                    atPath: staging.path, contents: nil,
                    attributes: [.protectionKey: FileProtectionType.complete]
                ) else {
                    throw ReceiptExportError.protectionUnavailable
                }
            }
            try protect(staging)
            try write(staging)
            if isDirectory {
                let entries = try manager.contentsOfDirectory(at: staging, includingPropertiesForKeys: nil)
                guard (1...6).contains(entries.count) else { throw ReceiptExportError.invalidOutput }
                var total = 0
                for entry in entries {
                    total += try validateFile(entry)
                    guard total <= maximumOutputBytes else { throw ReceiptExportError.invalidOutput }
                }
            } else {
                _ = try validateFile(staging)
            }
            // A writer can replace an inode. Reapply and verify protection before publishing.
            try protect(staging)
            guard renamex_np(staging.path, destination.path, UInt32(RENAME_EXCL)) == 0 else {
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
            }
        } catch {
            let failure = error
            do {
                try manager.removeItem(at: staging)
            } catch let cleanup as NSError where cleanup.domain == NSCocoaErrorDomain && [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(cleanup.code) {
                // A failed writer may already have removed its staging inode.
            } catch {
                throw ReceiptExportError.cleanupFailed
            }
            throw failure
        }
    }

    private static func existingValues(_ url: URL) throws -> URLResourceValues? {
        do {
            return try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        } catch let error as NSError where error.domain == NSCocoaErrorDomain
            && [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(error.code) {
            return nil
        }
    }

    private static func validateFile(_ url: URL) throws -> Int {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let bytes = values.fileSize, bytes > 0, bytes <= maximumOutputBytes else {
            throw ReceiptExportError.invalidOutput
        }
        try protect(url)
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.synchronize()
        try handle.close()
        return bytes
    }

    private static func protect(_ url: URL) throws {
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.protectionKey] as? FileProtectionType == .complete else {
            throw ReceiptExportError.protectionUnavailable
        }
    }
}
