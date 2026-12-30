import Foundation
import Testing
@testable import ScopeReceiptCore

struct MediaFileStoreTests {
    func root() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("ScopeReceipt-tests-\(UUID())") }

    @Test func journalRetainsReadyFilesUntilMetadataCommit() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let pending = PendingImport(jobID: UUID(), origin: .files)
        let incoming = root.appendingPathComponent("incoming.png")
        try Data([1, 2, 3]).write(to: incoming)
        try store.begin(pending)
        let asset = try store.prepare(pending, incoming: incoming) { source, derivative in
            #expect(try Data(contentsOf: source) == Data([1, 2, 3]))
            try Data([4, 5]).write(to: derivative)
            return ProcessedImageInfo(sourceBytes: 3, pixelWidth: 10, pixelHeight: 10)
        }
        #expect(store.isDurable(asset))
        let relaunched = try MediaFileStore(root: root)
        #expect(try relaunched.recover(pending) == asset)
        try relaunched.finish(pending)
        #expect(try relaunched.recover(pending) == nil)
        #expect(relaunched.isDurable(asset))
    }

    @Test func incompleteOrFailedImportNeverLooksDurable() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let pending = PendingImport(jobID: UUID(), origin: .photoLibrary)
        try store.begin(pending)
        #expect(try store.recover(pending) == nil)
        let incoming = root.appendingPathComponent("incoming")
        try Data([1]).write(to: incoming)
        #expect(throws: (any Error).self) {
            try store.prepare(pending, incoming: incoming) { _, _ in throw ScopeError.invalid("Unsupported photo") }
        }
        #expect(try store.recover(pending) == nil)
        try store.discard(pending, retaining: [])
    }

    @Test func referencedPhotoCannotBeDiscardedAndMissingFileIsNotDurable() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let pending = PendingImport(jobID: UUID(), origin: .files)
        let incoming = root.appendingPathComponent("incoming")
        try Data([1]).write(to: incoming)
        try store.begin(pending)
        let asset = try store.prepare(pending, incoming: incoming) { _, derivative in
            try Data([9]).write(to: derivative)
            return .init(sourceBytes: 1, pixelWidth: 1, pixelHeight: 1)
        }
        #expect(throws: (any Error).self) { try store.discard(pending, retaining: [asset]) }
        try FileManager.default.removeItem(at: store.url(for: asset.derivativePath))
        #expect(!store.isDurable(asset))
        #expect(try store.recover(pending) == nil)
    }

    @Test func unsafePathsAndOversizeSourcesFail() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        for path in ["../private", "/tmp/leak", "a/b", "", "a/../b", "a/b/c/d"] {
            #expect(throws: (any Error).self) { try store.url(for: path) }
        }
        let incoming = root.appendingPathComponent("large")
        #expect(FileManager.default.createFile(atPath: incoming.path, contents: nil))
        let handle = try FileHandle(forWritingTo: incoming)
        try handle.truncate(atOffset: 20 * 1_024 * 1_024 + 1)
        try handle.close()
        let pending = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(pending)
        #expect(throws: (any Error).self) {
            try store.prepare(pending, incoming: incoming) { _, _ in Issue.record("Processor must not see an over-limit source"); return .init(sourceBytes: 1, pixelWidth: 1, pixelHeight: 1) }
        }
        #expect(try store.recover(pending) == nil)
    }

    @Test func readyJournalRecoversUnmovedStaging() throws {
        let fixture = try stagedReadyImport()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        #expect(!FileManager.default.fileExists(atPath: fixture.final.path))
        let relaunched = try MediaFileStore(root: fixture.root)
        #expect(try relaunched.recover(fixture.pending) == fixture.asset)
        #expect(relaunched.isDurable(fixture.asset))
        #expect(!FileManager.default.fileExists(atPath: fixture.staging.path))
        #expect(try relaunched.recover(fixture.pending) == fixture.asset)
        try relaunched.finish(fixture.pending)
        #expect(relaunched.isDurable(fixture.asset))
    }

    @Test func readyJournalDoesNotPublishIncompleteOrSymlinkedStaging() throws {
        let corrupt = try stagedReadyImport()
        defer { try? FileManager.default.removeItem(at: corrupt.root) }
        try Data([9, 9]).write(to: corrupt.staging.appendingPathComponent("source"))
        let relaunchedCorrupt = try MediaFileStore(root: corrupt.root)
        #expect(try relaunchedCorrupt.recover(corrupt.pending) == nil)
        #expect(!FileManager.default.fileExists(atPath: corrupt.final.path))
        #expect(FileManager.default.fileExists(atPath: corrupt.staging.path))
        try FileManager.default.removeItem(at: corrupt.staging)
        #expect(try relaunchedCorrupt.recover(corrupt.pending) == nil)
        #expect(!FileManager.default.fileExists(atPath: corrupt.final.path))

        let symlinked = try stagedReadyImport()
        defer { try? FileManager.default.removeItem(at: symlinked.root) }
        let external = symlinked.root.appendingPathComponent("external.jpg")
        try Data([7, 8]).write(to: external)
        let derivative = symlinked.staging.appendingPathComponent("share.jpg")
        try FileManager.default.removeItem(at: derivative)
        try FileManager.default.createSymbolicLink(at: derivative, withDestinationURL: external)
        let relaunchedSymlink = try MediaFileStore(root: symlinked.root)
        #expect(try relaunchedSymlink.recover(symlinked.pending) == nil)
        #expect(!FileManager.default.fileExists(atPath: symlinked.final.path))
        #expect(FileManager.default.fileExists(atPath: symlinked.staging.path))
    }

    @Test func deletionTargetsOneJobAndCleanupIsRetryable() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let a = PendingImport(jobID: UUID(), origin: .files), b = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(a); try store.begin(b)
        try store.removeJob(a.jobID)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent(".staging/\(a.jobID)/\(a.id)").path))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent(".staging/\(b.jobID)/\(b.id)").path))
        try store.removeJob(a.jobID)
    }

    @Test func symlinkedOrNonDirectoryStorageRootsAreRejected() throws {
        let base = root(); defer { try? FileManager.default.removeItem(at: base) }
        let external = base.appendingPathComponent("external")
        let sentinel = try externalSentinel(in: external)

        let linkedRoot = base.appendingPathComponent("linked-root")
        try FileManager.default.createSymbolicLink(at: linkedRoot, withDestinationURL: external)
        #expect(throws: (any Error).self) { try MediaFileStore(root: linkedRoot) }
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: linkedRoot.path)) != nil)

        let danglingRoot = base.appendingPathComponent("dangling-root")
        try FileManager.default.createSymbolicLink(at: danglingRoot, withDestinationURL: base.appendingPathComponent("missing-target"))
        #expect(throws: (any Error).self) { try MediaFileStore(root: danglingRoot) }

        let regularRoot = base.appendingPathComponent("regular-root")
        try Data([1]).write(to: regularRoot)
        #expect(throws: (any Error).self) { try MediaFileStore(root: regularRoot) }

        let linkedJournalsRoot = base.appendingPathComponent("linked-journals-root")
        try FileManager.default.createDirectory(at: linkedJournalsRoot, withIntermediateDirectories: false)
        try FileManager.default.createSymbolicLink(at: linkedJournalsRoot.appendingPathComponent(".journals"), withDestinationURL: external)
        #expect(throws: (any Error).self) { try MediaFileStore(root: linkedJournalsRoot) }

        let linkedStagingRoot = base.appendingPathComponent("linked-staging-root")
        try FileManager.default.createDirectory(at: linkedStagingRoot, withIntermediateDirectories: false)
        try FileManager.default.createSymbolicLink(at: linkedStagingRoot.appendingPathComponent(".staging"), withDestinationURL: external)
        #expect(throws: (any Error).self) { try MediaFileStore(root: linkedStagingRoot) }

        #expect(FileManager.default.fileExists(atPath: sentinel.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: external.path) == ["sentinel.txt"])
    }

    @Test func linkedStagingPathsAndProcessorOutputsAreRejected() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let external = root.appendingPathComponent("external")
        let sentinel = try externalSentinel(in: external)
        let incoming = root.appendingPathComponent("incoming")
        try Data([1, 2, 3]).write(to: incoming)

        // An existing linked source in staging blocks preparation before copying.
        let pending = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(pending)
        let stage = root.appendingPathComponent(".staging/\(pending.jobID.uuidString)/\(pending.id.uuidString)")
        let final = root.appendingPathComponent("\(pending.jobID.uuidString)/\(pending.id.uuidString)")
        try FileManager.default.createSymbolicLink(at: stage.appendingPathComponent("source"), withDestinationURL: sentinel)
        #expect(throws: (any Error).self) {
            try store.prepare(pending, incoming: incoming) { _, derivative in
                try Data([4]).write(to: derivative)
                return .init(sourceBytes: 3, pixelWidth: 1, pixelHeight: 1)
            }
        }
        #expect(try store.recover(pending) == nil)
        #expect(!FileManager.default.fileExists(atPath: final.path))
        #expect(try Data(contentsOf: sentinel) == Data([0xA5, 0x5A]))
        try store.discard(pending, retaining: [])

        // A processor that swaps either staged file for an external link cannot publish.
        for replaceDerivative in [true, false] {
            let pending = PendingImport(jobID: UUID(), origin: .files)
            try store.begin(pending)
            #expect(throws: (any Error).self) {
                try store.prepare(pending, incoming: incoming) { source, derivative in
                    let replaced = replaceDerivative ? derivative : source
                    try Data(replaceDerivative ? [4] : [1, 2, 3]).write(to: replaced)
                    try FileManager.default.removeItem(at: replaced)
                    try FileManager.default.createSymbolicLink(at: replaced, withDestinationURL: sentinel)
                    return .init(sourceBytes: 3, pixelWidth: 1, pixelHeight: 1)
                }
            }
            #expect(try store.recover(pending) == nil)
            #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent(pending.jobID.uuidString).path))
            try store.discard(pending, retaining: [])
        }

        // A linked staging job directory is rejected before any journal is written.
        let linkedStageJob = PendingImport(jobID: UUID(), origin: .files)
        let jobLink = root.appendingPathComponent(".staging/\(linkedStageJob.jobID.uuidString)")
        try FileManager.default.createSymbolicLink(at: jobLink, withDestinationURL: external)
        #expect(throws: (any Error).self) { try store.begin(linkedStageJob) }
        #expect(try Data(contentsOf: sentinel) == Data([0xA5, 0x5A]))
        try FileManager.default.removeItem(at: jobLink)

        // A linked final parent cannot receive published files.
        let pendingFinalLink = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(pendingFinalLink)
        let finalParent = root.appendingPathComponent(pendingFinalLink.jobID.uuidString)
        try FileManager.default.createSymbolicLink(at: finalParent, withDestinationURL: external)
        #expect(throws: (any Error).self) {
            try store.prepare(pendingFinalLink, incoming: incoming) { _, derivative in
                try Data([4]).write(to: derivative)
                return .init(sourceBytes: 3, pixelWidth: 1, pixelHeight: 1)
            }
        }
        #expect(!FileManager.default.fileExists(atPath: finalParent.appendingPathComponent(pendingFinalLink.id.uuidString).path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: external.path) == ["sentinel.txt"])
        try FileManager.default.removeItem(at: finalParent)
        try store.discard(pendingFinalLink, retaining: [])
    }

    @Test func linkedJournalsFailClosedForReadsWritesAndCleanup() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let pending = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(pending)
        let journals = root.appendingPathComponent(".journals")
        let journal = journals.appendingPathComponent("\(pending.jobID.uuidString)-\(pending.id.uuidString).json")
        let saved = try Data(contentsOf: journal)
        let external = root.appendingPathComponent("external")
        let externalJournal = try externalSentinel(in: external, name: "journal.json", bytes: Array(saved))
        try FileManager.default.removeItem(at: journal)
        try FileManager.default.createSymbolicLink(at: journal, withDestinationURL: externalJournal)
        #expect(throws: (any Error).self) { try store.recover(pending) }
        #expect(throws: (any Error).self) {
            try store.prepare(pending, incoming: root.appendingPathComponent("incoming")) { _, _ in
                .init(sourceBytes: 1, pixelWidth: 1, pixelHeight: 1)
            }
        }
        #expect(try Data(contentsOf: externalJournal) == saved)

        // Dangling journal links and directory-shaped journals are unsafe, not absent.
        try FileManager.default.removeItem(at: journal)
        try FileManager.default.createSymbolicLink(at: journal, withDestinationURL: external.appendingPathComponent("missing.json"))
        #expect(throws: (any Error).self) { try store.recover(pending) }
        try FileManager.default.removeItem(at: journal)
        try FileManager.default.createDirectory(at: journal, withIntermediateDirectories: false)
        #expect(throws: (any Error).self) { try store.recover(pending) }
        try FileManager.default.removeItem(at: journal)

        try store.begin(pending)
        let savedAgain = try Data(contentsOf: journal)
        // A fresh journal carries a new startedAt, so reseed the external sentinel before linking.
        try savedAgain.write(to: externalJournal)
        try FileManager.default.removeItem(at: journals)
        try FileManager.default.createSymbolicLink(at: journals, withDestinationURL: external)
        #expect(throws: (any Error).self) { try MediaFileStore(root: root) }
        #expect(throws: (any Error).self) { try store.recover(pending) }
        #expect(throws: (any Error).self) { try store.finish(pending) }
        #expect(throws: (any Error).self) { try store.discard(pending, retaining: []) }
        #expect(throws: (any Error).self) { try store.removeJob(pending.jobID) }
        let stage = root.appendingPathComponent(".staging/\(pending.jobID.uuidString)/\(pending.id.uuidString)")
        #expect(FileManager.default.fileExists(atPath: stage.path))
        #expect(try Data(contentsOf: externalJournal) == savedAgain)
    }

    @Test func cleanupSkipsMissingRootsAndUnlinksLeafSymlinksWithoutFollowing() throws {
        let missingRoot = root(); defer { try? FileManager.default.removeItem(at: missingRoot) }
        let missingStore = try MediaFileStore(root: missingRoot)
        let orphan = PendingImport(jobID: UUID(), origin: .files)
        try missingStore.begin(orphan)
        try FileManager.default.removeItem(at: missingRoot)
        try missingStore.removeJob(orphan.jobID)
        try missingStore.finish(orphan)
        try missingStore.discard(orphan, retaining: [])
        #expect(throws: (any Error).self) { try missingStore.begin(orphan) }

        let storeRoot = root(); defer { try? FileManager.default.removeItem(at: storeRoot) }
        let store = try MediaFileStore(root: storeRoot)
        let external = storeRoot.appendingPathComponent("external")
        let externalFile = try externalSentinel(in: external)
        let externalDir = external.appendingPathComponent("keep")
        try FileManager.default.createDirectory(at: externalDir, withIntermediateDirectories: false)
        let externalDirSentinel = externalDir.appendingPathComponent("keep.txt")
        try Data([6, 7]).write(to: externalDirSentinel)

        // Discarding a linked staging leaf removes only the link and its own journal.
        let pending = PendingImport(jobID: UUID(), origin: .files)
        try store.begin(pending)
        let stage = storeRoot.appendingPathComponent(".staging/\(pending.jobID.uuidString)/\(pending.id.uuidString)")
        let journal = storeRoot.appendingPathComponent(".journals/\(pending.jobID.uuidString)-\(pending.id.uuidString).json")
        try FileManager.default.removeItem(at: stage)
        try FileManager.default.createSymbolicLink(at: stage, withDestinationURL: externalDir)
        try store.discard(pending, retaining: [])
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: stage.path)) == nil)
        #expect(FileManager.default.fileExists(atPath: externalDirSentinel.path))
        #expect(!FileManager.default.fileExists(atPath: journal.path))

        // Job removal unlinks directory and journal leaf symlinks without touching their targets.
        let linkedJob = UUID()
        let finalJob = storeRoot.appendingPathComponent(linkedJob.uuidString)
        try FileManager.default.createDirectory(at: finalJob, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: finalJob.appendingPathComponent("linked.jpg"), withDestinationURL: externalFile)
        let stagingJob = storeRoot.appendingPathComponent(".staging/\(linkedJob.uuidString)")
        try FileManager.default.createDirectory(at: stagingJob, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: stagingJob.appendingPathComponent("linked-dir"), withDestinationURL: externalDir)
        let journalLink = storeRoot.appendingPathComponent(".journals/\(linkedJob.uuidString)-\(UUID().uuidString).json")
        try FileManager.default.createSymbolicLink(at: journalLink, withDestinationURL: externalFile)
        try store.removeJob(linkedJob)
        #expect(!FileManager.default.fileExists(atPath: finalJob.path))
        #expect(!FileManager.default.fileExists(atPath: stagingJob.path))
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: journalLink.path)) == nil)
        #expect(try Data(contentsOf: externalFile) == Data([0xA5, 0x5A]))
        #expect(FileManager.default.fileExists(atPath: externalDirSentinel.path))

        // A symlink at the job directory itself is unlinked, not traversed.
        let directoryLinkJob = UUID()
        let directoryLink = storeRoot.appendingPathComponent(directoryLinkJob.uuidString)
        try FileManager.default.createSymbolicLink(at: directoryLink, withDestinationURL: externalDir)
        try store.removeJob(directoryLinkJob)
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: directoryLink.path)) == nil)
        #expect(FileManager.default.fileExists(atPath: externalDirSentinel.path))

        // Linked storage subdirectories stop deletion before any target is removed.
        let guardedRoot = root(); defer { try? FileManager.default.removeItem(at: guardedRoot) }
        let guarded = try MediaFileStore(root: guardedRoot)
        let guardedPending = PendingImport(jobID: UUID(), origin: .files)
        try guarded.begin(guardedPending)
        let stagingRoot = guardedRoot.appendingPathComponent(".staging")
        try FileManager.default.removeItem(at: stagingRoot)
        try FileManager.default.createSymbolicLink(at: stagingRoot, withDestinationURL: externalDir)
        let guardedJournal = guardedRoot.appendingPathComponent(".journals/\(guardedPending.jobID.uuidString)-\(guardedPending.id.uuidString).json")
        #expect(throws: (any Error).self) { try guarded.removeJob(guardedPending.jobID) }
        #expect(throws: (any Error).self) { try guarded.finish(guardedPending) }
        #expect(FileManager.default.fileExists(atPath: guardedJournal.path))
        #expect(FileManager.default.fileExists(atPath: externalDirSentinel.path))

        // Missing staging root makes cleanup a no-op, while beginning a new import fails closed.
        let partialRoot = root(); defer { try? FileManager.default.removeItem(at: partialRoot) }
        let partial = try MediaFileStore(root: partialRoot)
        let partialPending = PendingImport(jobID: UUID(), origin: .files)
        try partial.begin(partialPending)
        try FileManager.default.removeItem(at: partialRoot.appendingPathComponent(".staging"))
        try partial.finish(partialPending)
        #expect(!FileManager.default.fileExists(atPath: partialRoot.appendingPathComponent(".journals/\(partialPending.jobID.uuidString)-\(partialPending.id.uuidString).json").path))
        #expect(throws: (any Error).self) { try partial.begin(PendingImport(jobID: UUID(), origin: .files)) }
    }

    @Test func linkedFinalPhotoFilesAreNeitherDurableNorRecovered() throws {
        let root = root(); defer { try? FileManager.default.removeItem(at: root) }
        let store = try MediaFileStore(root: root)
        let pending = PendingImport(jobID: UUID(), origin: .files)
        let incoming = root.appendingPathComponent("incoming")
        try Data([1, 2, 3]).write(to: incoming)
        try store.begin(pending)
        let asset = try store.prepare(pending, incoming: incoming) { _, derivative in
            try Data([4, 5]).write(to: derivative)
            return .init(sourceBytes: 3, pixelWidth: 1, pixelHeight: 1)
        }
        let external = root.appendingPathComponent("external.jpg")
        try Data([9]).write(to: external)
        let derivativeURL = try store.url(for: asset.derivativePath)
        try FileManager.default.removeItem(at: derivativeURL)
        try FileManager.default.createSymbolicLink(at: derivativeURL, withDestinationURL: external)
        #expect(!store.isDurable(asset))
        #expect(throws: (any Error).self) { try store.url(for: asset.derivativePath) }
        #expect(try store.recover(pending) == nil)

        let externalDir = root.appendingPathComponent("external-dir")
        try FileManager.default.createDirectory(at: externalDir, withIntermediateDirectories: false)
        try Data([4, 5]).write(to: externalDir.appendingPathComponent("share.jpg"))
        let photoDir = derivativeURL.deletingLastPathComponent()
        try FileManager.default.removeItem(at: photoDir)
        let jobDir = root.appendingPathComponent(asset.jobID.uuidString)
        try FileManager.default.removeItem(at: jobDir)
        try FileManager.default.createSymbolicLink(at: jobDir, withDestinationURL: externalDir)
        #expect(throws: (any Error).self) { try store.url(for: asset.derivativePath) }
        #expect(!store.isDurable(asset))
    }

    private func externalSentinel(in directory: URL, name: String = "sentinel.txt", bytes: [UInt8] = [0xA5, 0x5A]) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(name)
        try Data(bytes).write(to: url)
        return url
    }

    private func stagedReadyImport() throws -> (root: URL, pending: PendingImport, asset: MediaAsset, staging: URL, final: URL) {
        let root = root()
        do {
            let store = try MediaFileStore(root: root)
            let pending = PendingImport(jobID: UUID(), origin: .files)
            let incoming = root.appendingPathComponent("incoming.png")
            try Data([1, 2, 3]).write(to: incoming)
            try store.begin(pending)
            let asset = try store.prepare(pending, incoming: incoming) { source, derivative in
                #expect(try Data(contentsOf: source) == Data([1, 2, 3]))
                try Data([4, 5]).write(to: derivative)
                return ProcessedImageInfo(sourceBytes: 3, pixelWidth: 10, pixelHeight: 10)
            }
            let staging = root.appendingPathComponent(".staging/\(pending.jobID.uuidString)/\(pending.id.uuidString)")
            let final = root.appendingPathComponent("\(pending.jobID.uuidString)/\(pending.id.uuidString)")
            try FileManager.default.moveItem(at: final, to: staging)
            return (root, pending, asset, staging, final)
        } catch {
            try? FileManager.default.removeItem(at: root)
            throw error
        }
    }
}
