import Darwin
import Foundation

// All partial files stay in a private, protected directory; only complete files are published.
enum MediaFileIO {
    static func withStagingDirectory<Value>(in parent: URL, _ body: (URL) throws -> Value) throws -> Value {
        guard parent.isFileURL else { throw MediaImportError.invalidFile }
        let directory = parent.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false, attributes: [
            .protectionKey: FileProtectionType.complete, .posixPermissions: 0o700
        ])
        // Cleanup must not replace the original error or delete a published destination.
        defer { try? FileManager.default.removeItem(at: directory) }
        return try body(directory)
    }

    static func requireAbsent(_ destination: URL) throws {
        guard destination.isFileURL else { throw MediaImportError.invalidFile }
        var attributes = stat()
        if lstat(destination.path, &attributes) == 0 { throw MediaImportError.destinationExists }
        guard errno == ENOENT else { throw posixError() }
    }

    static func createProtectedFile(at url: URL) throws {
        let descriptor = open(url.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode_t(0o600))
        guard descriptor >= 0 else { throw posixError() }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? handle.close() }
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path)
        try handle.close()
    }

    @discardableResult
    static func copyBounded(source: URL, to destination: URL) throws -> Int64 {
        guard source.isFileURL else { throw MediaImportError.invalidFile }
        let hasSecurityAccess = source.startAccessingSecurityScopedResource()
        defer { if hasSecurityAccess { source.stopAccessingSecurityScopedResource() } }
        // NONBLOCK keeps a provider-supplied FIFO from hanging before the regular-file check.
        let descriptor = open(source.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else { throw posixError() }
        let input = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? input.close() }
        var initial = stat()
        guard fstat(descriptor, &initial) == 0 else { throw posixError() }
        guard initial.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG) else { throw MediaImportError.invalidFile }
        guard initial.st_size > 0 else { throw MediaImportError.invalidImage }
        guard initial.st_size <= MediaLimits.maximumSourceBytes else { throw MediaImportError.sourceTooLarge }

        try createProtectedFile(at: destination)
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var copied: Int64 = 0
        while true {
            try Task.checkCancellation()
            guard let chunk = try input.read(upToCount: 64 * 1_024), !chunk.isEmpty else { break }
            guard Int64(chunk.count) <= MediaLimits.maximumSourceBytes - copied else {
                throw MediaImportError.sourceTooLarge
            }
            try output.write(contentsOf: chunk)
            copied += Int64(chunk.count)
        }
        var final = stat()
        guard fstat(descriptor, &final) == 0 else { throw posixError() }
        guard copied == initial.st_size, final.st_size == initial.st_size,
              final.st_mtimespec.tv_sec == initial.st_mtimespec.tv_sec,
              final.st_mtimespec.tv_nsec == initial.st_mtimespec.tv_nsec,
              final.st_ctimespec.tv_sec == initial.st_ctimespec.tv_sec,
              final.st_ctimespec.tv_nsec == initial.st_ctimespec.tv_nsec else {
            throw MediaImportError.sourceChanged
        }
        try output.synchronize()
        try output.close()
        try input.close()
        return copied
    }

    static func synchronize(at url: URL) throws {
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.synchronize()
        try handle.close()
    }

    static func publish(_ staged: URL, to destination: URL) throws {
        try Task.checkCancellation()
        // link(2) is atomic and fails for *any* existing entry, including dangling symlinks.
        // Staging beside the destination keeps both files on the same filesystem.
        guard link(staged.path, destination.path) == 0 else {
            if errno == EEXIST { throw MediaImportError.destinationExists }
            throw posixError()
        }
    }

    static func publishTemporary(_ staged: URL, extension fileExtension: String) throws -> URL {
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathExtension(fileExtension)
        try publish(staged, to: destination)
        return destination
    }

    private static func posixError() -> NSError {
        NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
    }
}
