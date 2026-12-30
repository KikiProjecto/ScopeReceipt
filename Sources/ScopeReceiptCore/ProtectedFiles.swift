import Foundation

/// Uses operating-system protection on iOS; never substitutes a weaker class on failure.
public enum ProtectedFiles {
    public static func createDirectory(_ url: URL) throws {
        #if os(iOS)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true,
                                                attributes: [.protectionKey: FileProtectionType.complete])
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        #else
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        #endif
    }

    public static func write(_ data: Data, to url: URL) throws {
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
    }

    public static func protect(_ url: URL) throws {
        #if os(iOS)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        #endif
    }

    /// Reports any directory entry, including a dangling symbolic link. Only the entry itself is
    /// inspected, so operating-system aliases above an app-owned root remain valid.
    public static func entryExists(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isSymbolicLinkKey])) != nil
    }

    public static func isRealDirectory(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return false }
        return values.isDirectory == true && values.isSymbolicLink != true
    }

    /// Returns the byte count only for a real regular file, never for a link, directory or special entry.
    public static func realFileSize(_ url: URL) -> Int64? {
        guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
              values.isRegularFile == true, values.isSymbolicLink != true, let bytes = values.fileSize else { return nil }
        return Int64(bytes)
    }

    public static func requireRealDirectory(_ url: URL, message: String) throws {
        guard isRealDirectory(url) else { throw ScopeError.invalid(message) }
    }

    public static func ensureRealDirectory(_ url: URL, message: String) throws {
        if entryExists(url) {
            guard isRealDirectory(url) else { throw ScopeError.invalid(message) }
            return
        }
        try createDirectory(url)
        guard isRealDirectory(url) else { throw ScopeError.invalid(message) }
    }

    /// Rejects links and special entries anywhere below an existing app-owned directory.
    public static func validateTree(at root: URL, message: String) throws {
        try requireRealDirectory(root, message: message)
        let children: [URL]
        do {
            children = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        } catch {
            throw ScopeError.invalid(message)
        }
        for child in children {
            guard let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]) else {
                throw ScopeError.invalid(message)
            }
            if values.isSymbolicLink == true { throw ScopeError.invalid(message) }
            if values.isDirectory == true {
                try validateTree(at: child, message: message)
            } else if values.isRegularFile != true {
                throw ScopeError.invalid(message)
            }
        }
    }

    /// Validates every app-owned ancestor before cleanup. A missing ancestor means there is nothing
    /// to remove; a linked or non-directory ancestor stops cleanup before any mutation. The leaf
    /// itself may be a link, which the caller may unlink without following it.
    public static func cleanupTarget(_ url: URL, ancestors: [URL], message: String) throws -> URL? {
        for ancestor in ancestors {
            guard entryExists(ancestor) else { return nil }
            guard isRealDirectory(ancestor) else { throw ScopeError.invalid(message) }
        }
        return entryExists(url) ? url : nil
    }
}
