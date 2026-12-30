import Foundation

public struct ProcessedImageInfo: Equatable, Sendable {
    public let sourceBytes: Int64
    public let pixelWidth: Int
    public let pixelHeight: Int
    public init(sourceBytes: Int64, pixelWidth: Int, pixelHeight: Int) {
        self.sourceBytes = sourceBytes; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight
    }
}

/// The journal bridges filesystem preparation and a separately committed structured record.
/// Callers serialize mutations, commit metadata explicitly, then finish the journal.
public struct MediaFileStore: Sendable {
    public let root: URL
    private let maximumBytes: Int64 = 20 * 1_024 * 1_024
    private static let unsafeStorageMessage = "App-managed photo storage is unexpectedly linked or unavailable."

    private struct Journal: Codable {
        let pending: PendingImport
        var readyAsset: MediaAsset?
    }

    public init(root: URL) throws {
        self.root = root.standardizedFileURL
        try ensureRealDirectory(self.root)
        try ensureRealDirectory(journalsRoot)
        try ensureRealDirectory(stagingRoot)
    }

    public func url(for relativePath: String) throws -> URL {
        let components = relativePath.split(separator: "/", omittingEmptySubsequences: false)
        guard components.count == 3, let job = UUID(uuidString: String(components[0])),
              let asset = UUID(uuidString: String(components[1])),
              components[0] == Substring(job.uuidString), components[1] == Substring(asset.uuidString),
              ["source", "share.jpg"].contains(String(components[2])) else {
            throw ScopeError.invalid("The photo path is invalid; no external file was opened.")
        }
        let result = root.appendingPathComponent(relativePath)
        for path in [root, result.deletingLastPathComponent().deletingLastPathComponent(), result.deletingLastPathComponent(), result] {
            if (try? path.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
                throw ScopeError.invalid("A photo path unexpectedly points outside app-managed storage.")
            }
        }
        return result
    }

    public func begin(_ pending: PendingImport) throws {
        try requireRealDirectory(root)
        try requireRealDirectory(journalsRoot)
        try requireRealDirectory(stagingRoot)
        let journalURL = journalURL(pending)
        guard !entryExists(journalURL), !entryExists(finalDirectory(pending)) else {
            throw ScopeError.invalid("This photo import already exists. Recover it before retrying.")
        }
        try ensureRealDirectory(stagingJobDirectory(pending))
        try ensureRealDirectory(stagingDirectory(pending))
        try save(Journal(pending: pending), at: journalURL)
    }

    public func prepare(_ pending: PendingImport, incoming: URL,
                        processor: (URL, URL) throws -> ProcessedImageInfo) throws -> MediaAsset {
        let journal = try readJournal(pending)
        guard journal.readyAsset == nil else { throw ScopeError.invalid("This import is already prepared.") }
        try requireRealDirectory(root)
        try requireRealDirectory(stagingRoot)
        try requireRealDirectory(stagingJobDirectory(pending))
        let stage = stagingDirectory(pending)
        try requireRealDirectory(stage)
        let source = stage.appendingPathComponent("source")
        let derivative = stage.appendingPathComponent("share.jpg")
        guard !entryExists(source), !entryExists(derivative) else {
            throw ScopeError.invalid("This import was interrupted. Dismiss it and select the photo again.")
        }
        do {
            try copyBounded(incoming, to: source)
            let info = try processor(source, derivative)
            guard isRealDirectory(stage), let byteCount = realFileSize(source), byteCount == info.sourceBytes,
                  let derivativeBytes = realFileSize(derivative), derivativeBytes > 0 else {
                throw ScopeError.invalid("Photo preparation did not finish.")
            }
            try ProtectedFiles.protect(source); try ProtectedFiles.protect(derivative)
            let prefix = "\(pending.jobID.uuidString)/\(pending.id.uuidString)"
            let asset = MediaAsset(id: pending.id, jobID: pending.jobID, origin: pending.origin,
                                   sourcePath: "\(prefix)/source", derivativePath: "\(prefix)/share.jpg",
                                   importedAt: pending.startedAt, sourceBytes: byteCount,
                                   pixelWidth: info.pixelWidth, pixelHeight: info.pixelHeight)
            try asset.validate()
            let final = finalDirectory(pending)
            let parent = final.deletingLastPathComponent()
            guard !entryExists(final) else {
                throw ScopeError.invalid("This photo import already exists. Recover it before retrying.")
            }
            if entryExists(parent) { guard isRealDirectory(parent) else { throw unsafeStorageError() } }
            // Ready journal first: crash before rename leaves a recoverable failed/pending item, not false success.
            try save(Journal(pending: pending, readyAsset: asset), at: journalURL(pending))
            try ensureRealDirectory(parent)
            guard !entryExists(final), isRealDirectory(parent) else { throw unsafeStorageError() }
            try FileManager.default.moveItem(at: stage, to: final)
            guard isDurable(asset) else { throw ScopeError.missing("Prepared photo files are not readable. Unlock the device and retry.") }
            return asset
        } catch {
            // Keep the journal and any bytes until explicit discard or relaunch reconciliation.
            throw error
        }
    }

    public func recover(_ pending: PendingImport) throws -> MediaAsset? {
        try requireRealDirectory(root)
        try requireRealDirectory(journalsRoot)
        guard entryExists(journalURL(pending)) else { return nil }
        let journal = try readJournal(pending)
        guard let asset = journal.readyAsset, asset.id == pending.id, asset.jobID == pending.jobID else { return nil }
        if isDurable(asset) { return asset }
        // A crash after the ready journal but before the final rename leaves valid staged files.
        // Finish that rename only when the staged paths are real, symlink-free and match the journal.
        guard (try? asset.validate()) != nil,
              !entryExists(finalDirectory(pending)),
              stagedAssetIsComplete(asset, pending: pending) else { return nil }
        let parent = finalDirectory(pending).deletingLastPathComponent()
        if entryExists(parent) {
            guard isRealDirectory(parent) else { return nil }
        } else {
            try ProtectedFiles.createDirectory(parent)
            guard isRealDirectory(parent), !entryExists(finalDirectory(pending)) else { return nil }
        }
        try FileManager.default.moveItem(at: stagingDirectory(pending), to: finalDirectory(pending))
        return isDurable(asset) ? asset : nil
    }

    public func finish(_ pending: PendingImport) throws {
        let journal = try cleanupTarget(journalURL(pending), ancestors: [root, journalsRoot])
        let stage = try cleanupTarget(stagingDirectory(pending),
                                      ancestors: [root, stagingRoot, stagingJobDirectory(pending)])
        for target in [journal, stage] {
            if let target { try FileManager.default.removeItem(at: target) }
        }
    }

    public func isDurable(_ asset: MediaAsset) -> Bool {
        do {
            try asset.validate()
            let source = try url(for: asset.sourcePath), derivative = try url(for: asset.derivativePath)
            guard let sourceSize = realFileSize(source), let derivativeSize = realFileSize(derivative) else { return false }
            return FileManager.default.isReadableFile(atPath: source.path)
                && FileManager.default.isReadableFile(atPath: derivative.path)
                && sourceSize == asset.sourceBytes && derivativeSize > 0
        } catch { return false }
    }

    public func discard(_ pending: PendingImport, retaining assets: [MediaAsset]) throws {
        guard !assets.contains(where: { $0.id == pending.id }) else { throw ScopeError.invalid("A referenced photo cannot be discarded.") }
        let stage = try cleanupTarget(stagingDirectory(pending),
                                      ancestors: [root, stagingRoot, stagingJobDirectory(pending)])
        let final = try cleanupTarget(finalDirectory(pending),
                                      ancestors: [root, finalDirectory(pending).deletingLastPathComponent()])
        let journal = try cleanupTarget(journalURL(pending), ancestors: [root, journalsRoot])
        for target in [stage, final, journal] {
            if let target { try FileManager.default.removeItem(at: target) }
        }
    }

    /// Invoke only after the metadata deletion and cleanup tombstone are durably committed.
    public func removeJob(_ jobID: UUID) throws {
        guard entryExists(root) else { return }
        try requireRealDirectory(root)
        if entryExists(stagingRoot) { guard isRealDirectory(stagingRoot) else { throw unsafeStorageError() } }
        if entryExists(journalsRoot) { guard isRealDirectory(journalsRoot) else { throw unsafeStorageError() } }
        var targets: [URL] = []
        let final = root.appendingPathComponent(jobID.uuidString)
        let stage = stagingRoot.appendingPathComponent(jobID.uuidString)
        if entryExists(final) { targets.append(final) }
        if entryExists(stage) { targets.append(stage) }
        if entryExists(journalsRoot) {
            let entries = try FileManager.default.contentsOfDirectory(at: journalsRoot, includingPropertiesForKeys: nil)
            targets.append(contentsOf: entries.filter { $0.lastPathComponent.hasPrefix(jobID.uuidString + "-") })
        }
        for target in targets { try FileManager.default.removeItem(at: target) }
    }

    public func clearCommittedJournals(for assets: [MediaAsset]) throws {
        for asset in assets {
            let item = PendingImport(id: asset.id, jobID: asset.jobID, origin: asset.origin, now: asset.importedAt)
            try finish(item)
        }
    }

    private func copyBounded(_ incoming: URL, to destination: URL) throws {
        let attributes = try FileManager.default.attributesOfItem(atPath: incoming.path)
        guard let bytes = attributes[.size] as? NSNumber, bytes.int64Value > 0, bytes.int64Value <= maximumBytes else {
            throw ScopeError.invalid("Choose a still photo no larger than 20 MiB.")
        }
        guard FileManager.default.createFile(atPath: destination.path, contents: nil),
              realFileSize(destination) != nil else {
            throw ScopeError.invalid("Cannot create protected photo storage. Free space and retry.")
        }
        try ProtectedFiles.protect(destination)
        let input = try FileHandle(forReadingFrom: incoming), output = try FileHandle(forWritingTo: destination)
        defer { try? input.close(); try? output.close() }
        var total: Int64 = 0
        while let chunk = try input.read(upToCount: 65_536), !chunk.isEmpty {
            total += Int64(chunk.count)
            guard total <= maximumBytes else { throw ScopeError.invalid("The source grew beyond 20 MiB. Choose a smaller photo.") }
            try output.write(contentsOf: chunk)
        }
        try output.synchronize()
        guard total > 0 else { throw ScopeError.invalid("The selected photo contains no bytes.") }
    }

    private var journalsRoot: URL { root.appendingPathComponent(".journals") }
    private var stagingRoot: URL { root.appendingPathComponent(".staging") }
    private func unsafeStorageError() -> ScopeError { ScopeError.invalid(Self.unsafeStorageMessage) }
    private func entryExists(_ url: URL) -> Bool { ProtectedFiles.entryExists(url) }
    private func isRealDirectory(_ url: URL) -> Bool { ProtectedFiles.isRealDirectory(url) }
    private func realFileSize(_ url: URL) -> Int64? { ProtectedFiles.realFileSize(url) }
    private func requireRealDirectory(_ url: URL) throws {
        try ProtectedFiles.requireRealDirectory(url, message: Self.unsafeStorageMessage)
    }
    private func ensureRealDirectory(_ url: URL) throws {
        try ProtectedFiles.ensureRealDirectory(url, message: Self.unsafeStorageMessage)
    }
    private func cleanupTarget(_ url: URL, ancestors: [URL]) throws -> URL? {
        try ProtectedFiles.cleanupTarget(url, ancestors: ancestors, message: Self.unsafeStorageMessage)
    }
    private func stagedAssetIsComplete(_ asset: MediaAsset, pending: PendingImport) -> Bool {
        let stageParent = stagingJobDirectory(pending)
        let stage = stagingDirectory(pending)
        guard isRealDirectory(root), isRealDirectory(stagingRoot), isRealDirectory(stageParent),
              isRealDirectory(stage),
              let entries = try? FileManager.default.contentsOfDirectory(at: stage, includingPropertiesForKeys: nil),
              Set(entries.map(\.lastPathComponent)) == ["source", "share.jpg"] else { return false }
        let source = stage.appendingPathComponent("source")
        let derivative = stage.appendingPathComponent("share.jpg")
        return realFileSize(source) == asset.sourceBytes
            && (realFileSize(derivative) ?? 0) > 0
            && FileManager.default.isReadableFile(atPath: source.path)
            && FileManager.default.isReadableFile(atPath: derivative.path)
    }
    private func stagingJobDirectory(_ pending: PendingImport) -> URL { stagingRoot.appendingPathComponent(pending.jobID.uuidString) }
    private func stagingDirectory(_ pending: PendingImport) -> URL { stagingJobDirectory(pending).appendingPathComponent(pending.id.uuidString) }
    private func finalDirectory(_ pending: PendingImport) -> URL { root.appendingPathComponent("\(pending.jobID.uuidString)/\(pending.id.uuidString)") }
    private func journalURL(_ pending: PendingImport) -> URL { journalsRoot.appendingPathComponent("\(pending.jobID.uuidString)-\(pending.id.uuidString).json") }
    private func readJournal(_ pending: PendingImport) throws -> Journal {
        let url = journalURL(pending)
        try requireRealDirectory(root)
        try requireRealDirectory(journalsRoot)
        guard realFileSize(url) != nil else { throw ScopeError.invalid("The photo import journal is missing or unsafe.") }
        let journal = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: url))
        guard journal.pending.id == pending.id, journal.pending.jobID == pending.jobID else { throw ScopeError.invalid("The photo import journal is inconsistent.") }
        return journal
    }
    private func save(_ journal: Journal, at url: URL) throws {
        try requireRealDirectory(root)
        try requireRealDirectory(journalsRoot)
        if entryExists(url), realFileSize(url) == nil { throw unsafeStorageError() }
        try ProtectedFiles.write(JSONEncoder().encode(journal), to: url)
    }
}
