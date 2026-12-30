import Foundation
import SwiftData
import Testing
import ScopeReceiptCore
@testable import ScopeReceipt

@MainActor
struct JobStoreTests {
    private func store() throws -> JobStore {
        let schema = Schema([StoredJob.self, DeletionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return try JobStore(container: container, mediaRoot: root.appendingPathComponent("Media"), exportRoot: root.appendingPathComponent("Exports"))
    }

    @Test func explicitSaveReloadAndOutsideNotes() throws {
        let store = try store()
        defer { try? FileManager.default.removeItem(at: store.mediaFiles.root.deletingLastPathComponent()) }
        var job = JobRecord()
        job.draft.reference = "Synthetic 27"
        job.draft.baseline = "Original clean"
        job.draft.unexpectedCondition = "Oven buildup"
        job.draft.extraWork = "Oven interior"
        job.draft.exclusions = "Oven interior excluded"
        job.draft.originalQuote = try Money.parse("220")
        job.draft.extraCharge = try Money.parse("45")
        try store.save(job)
        #expect(try store.record(job.id).draft.reference == "Synthetic 27")
        let version = try store.freeze(job.id)
        try store.addReply(jobID: job.id, versionID: version.id, choice: .originalScope, channel: .phone, note: "Operator noted phone reply")
        let reloaded = try store.record(job.id)
        #expect(reloaded.versions.count == 1)
        #expect(reloaded.replyNotes[0].versionID == version.id)
        #expect(reloaded.replyNotes[0].provenance.contains("Not independently verified"))
    }

    @Test func invalidUpdateLeavesCommittedRecord() throws {
        let store = try store()
        var job = JobRecord(); job.draft.reference = "Original"
        try store.save(job)
        job.draft.reference = String(repeating: "X", count: 81)
        #expect(throws: (any Error).self) { try store.save(job) }
        #expect(try store.record(job.id).draft.reference == "Original")
    }

    @Test func deletionTargetsOnlyConfirmedJob() throws {
        let store = try store()
        let a = JobRecord(), b = JobRecord()
        try store.save(a); try store.save(b)
        try store.delete(a.id)
        #expect(throws: (any Error).self) { try store.record(a.id) }
        #expect(try store.record(b.id).id == b.id)
    }
}

@MainActor
struct JobStoreRecoveryTests {
    @Test func canceledLoadDoesNotClearNextImport() throws {
        let schema = Schema([StoredJob.self, DeletionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try JobStore(container: container, mediaRoot: root.appendingPathComponent("Media"), exportRoot: root.appendingPathComponent("Exports"))
        let job = JobRecord(); try store.save(job)
        let old = try store.beginImport(jobID: job.id, origin: .photoLibrary)
        store.cancelPhotoLoad()
        try store.dismissImport(jobID: job.id, importID: old.id)
        _ = try store.beginImport(jobID: job.id, origin: .files)
        store.failImport(old, error: CancellationError())
        #expect(store.isImporting)
        #expect(store.importJobID == job.id)
    }

    @Test func deleteAllRemovesOnlyLocalRecordsAndPreparedExports() throws {
        let schema = Schema([StoredJob.self, DeletionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try JobStore(container: container, mediaRoot: root.appendingPathComponent("Media"), exportRoot: root.appendingPathComponent("Exports"))
        let job = JobRecord(); try store.save(job)
        let exports = store.exportRoot.appendingPathComponent(job.id.uuidString)
        try FileManager.default.createDirectory(at: exports, withIntermediateDirectories: true)
        try Data([1]).write(to: exports.appendingPathComponent("test.pdf"))
        try store.deleteAll()
        #expect(store.jobs.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: exports.path))
    }
}

@MainActor
struct JobStoreWriteFailureTests {
    @Test func readOnlyStoreRejectsWriteWithoutInventingSavedJob() throws {
        let schema = Schema([StoredJob.self, DeletionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, allowsSave: false, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try JobStore(container: container, mediaRoot: root.appendingPathComponent("Media"), exportRoot: root.appendingPathComponent("Exports"))
        #expect(throws: (any Error).self) { try store.save(JobRecord()) }
        #expect(store.jobs.isEmpty)
    }
}
