import Foundation
import Observation
import SwiftData
import ScopeReceiptCore

@MainActor @Observable
final class JobStore {
    private static let unsafeExportStorageMessage = "App-managed export storage is unexpectedly linked or unavailable."
    private let context: ModelContext
    let mediaFiles: MediaFileStore
    let exportRoot: URL
    private(set) var jobs: [JobRecord] = []
    private(set) var recoveryMessages: [String] = []
    private var exportCleanupMessage: String?
    private var importActivity = ImportActivity()
    var isImporting: Bool { importActivity.current != nil }
    var importJobID: UUID? { importActivity.current?.jobID }
    var canCancelPhotoLoad: Bool { isImporting && !importActivity.isPreparing }

    init(container: ModelContainer, mediaRoot: URL, exportRoot: URL) throws {
        context = ModelContext(container)
        context.autosaveEnabled = false
        mediaFiles = try MediaFileStore(root: mediaRoot)
        self.exportRoot = exportRoot
        try ProtectedFiles.ensureRealDirectory(exportRoot, message: Self.unsafeExportStorageMessage)
        // Prior share sessions are over on cold launch; clear their prepared copies, never job sources.
        var cleanupFailures: [String] = []
        do {
            try ProtectedFiles.requireRealDirectory(exportRoot, message: Self.unsafeExportStorageMessage)
            let oldEntries = try FileManager.default.contentsOfDirectory(at: exportRoot, includingPropertiesForKeys: nil)
            for old in oldEntries {
                do {
                    if let target = try ProtectedFiles.cleanupTarget(old, ancestors: [exportRoot], message: Self.unsafeExportStorageMessage) {
                        try FileManager.default.removeItem(at: target)
                    }
                } catch { cleanupFailures.append("\(old.lastPathComponent): \(error.localizedDescription)") }
            }
        } catch { cleanupFailures.append(error.localizedDescription) }
        if !cleanupFailures.isEmpty {
            exportCleanupMessage = "Some prepared export copies could not be cleared at launch. They will be retried on the next launch; shared copies are outside this app's control. \(cleanupFailures.joined(separator: "; "))"
        }
        try reload()
        reconcile()
    }

    func record(_ id: UUID) throws -> JobRecord {
        guard let job = jobs.first(where: { $0.id == id }) else { throw ScopeError.missing("This job is no longer available. Return to Jobs and retry.") }
        return job
    }

    func reload() throws {
        let rows = try context.fetch(FetchDescriptor<StoredJob>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
        var loaded: [JobRecord] = []
        for row in rows {
            let record = try JobDocument.decode(row.payload)
            guard record.id == row.id else { throw ScopeError.invalid("A job ID is inconsistent. Stored data was kept, not reset.") }
            loaded.append(record)
        }
        jobs = loaded
    }

    func save(_ input: JobRecord) throws {
        try input.validateIntegrity()
        let rows = try context.fetch(FetchDescriptor<StoredJob>())
        var job = input
        job.updatedAt = Date()
        // Committed history is append-only. A stale editing buffer may never replace newer history/import state.
        if let previous = jobs.first(where: { $0.id == job.id }) {
            guard job.versions.starts(with: previous.versions), job.replyNotes.starts(with: previous.replyNotes), job.media.starts(with: previous.media) else {
                throw ScopeError.invalid("This editing copy is out of date. Close it and reopen the current job; your committed history was kept.")
            }
        }
        let payload = try JobDocument(job: job).encoded()
        do {
            if let row = rows.first(where: { $0.id == job.id }) { row.payload = payload; row.updatedAt = job.updatedAt }
            else { context.insert(StoredJob(id: job.id, updatedAt: job.updatedAt, payload: payload)) }
            try context.save()
        } catch { context.rollback(); throw error }
        // No fallible read after commit: presenting a committed save as failed invites stale retries.
        jobs.removeAll { $0.id == job.id }; jobs.append(job); jobs.sort { $0.updatedAt > $1.updatedAt }
    }

    func saveDraft(_ draft: ScopeDraft, jobID: UUID) throws {
        var latest = try record(jobID)
        latest.draft = draft
        try save(latest)
    }

    func freeze(_ jobID: UUID) throws -> ScopeVersion {
        guard !isImporting else { throw ScopeError.invalid("Wait for photo preparation to finish before freezing.") }
        var latest = try record(jobID)
        let version = try latest.freeze(assetExists: { mediaFiles.isDurable($0) })
        try save(latest)
        return version
    }

    func addReply(jobID: UUID, versionID: UUID, replyCode: String, choice: ReplyChoice, channel: ReplyChannel, note: String) throws {
        var latest = try record(jobID)
        try latest.recordReply(replyCode: replyCode, expectedVersionID: versionID, choice: choice, channel: channel, note: note)
        try save(latest)
    }

    func archive(_ jobID: UUID) throws {
        guard importJobID != jobID else { throw ScopeError.invalid("Wait for this job's photo import to finish.") }
        var job = try record(jobID); job.isArchived.toggle(); try save(job)
    }

    func delete(_ jobID: UUID) throws {
        guard importJobID != jobID else { throw ScopeError.invalid("Wait for photo preparation to finish before deleting this job.") }
        let rows = try context.fetch(FetchDescriptor<StoredJob>())
        guard let row = rows.first(where: { $0.id == jobID }) else { throw ScopeError.missing("This job was already removed.") }
        do {
            context.insert(DeletionTask(jobID: jobID)); context.delete(row); try context.save()
        } catch { context.rollback(); throw error }
        jobs.removeAll { $0.id == jobID }
        do { try processDeletions() }
        catch { recoveryMessages.append("Job removed from the list. Private-file cleanup is pending; use Retry recovery before handing off this device. \(error.localizedDescription)") }
    }

    func deleteAll() throws {
        guard !isImporting else { throw ScopeError.invalid("Wait for photo preparation before deleting all local records.") }
        let rows = try context.fetch(FetchDescriptor<StoredJob>())
        do {
            for row in rows { context.insert(DeletionTask(jobID: row.id)); context.delete(row) }
            try context.save()
        } catch { context.rollback(); throw error }
        jobs = []
        do { try processDeletions() }
        catch { recoveryMessages.append("Records removed; private-file cleanup is pending. Retry recovery before handing off this device. \(error.localizedDescription)") }
    }

    func beginImport(jobID: UUID, origin: MediaOrigin) throws -> PendingImport {
        guard !isImporting else { throw ScopeError.invalid("Prepare one photo at a time. Please wait for the current import.") }
        var job = try record(jobID)
        guard job.draft.photos.count + job.pendingImports.count < 6 else { throw ScopeError.invalid("This version already has six selected or pending photos. Remove or dismiss one before adding another.") }
        let pending = PendingImport(jobID: jobID, origin: origin)
        job.pendingImports.append(pending)
        try save(job) // Explicit DB journal first, even if picker/cloud file has not arrived.
        try importActivity.begin(pending)
        do { try mediaFiles.begin(pending) }
        catch { failImport(pending, error: error); throw error }
        return pending
    }

    func importFile(_ url: URL, pending: PendingImport) async throws {
        try importActivity.startPreparing(pending)
        let files = mediaFiles
        do {
            let asset = try await Task.detached(priority: .userInitiated) {
                try files.prepare(pending, incoming: url) { source, derivative in
                    let info = try ImageProcessor.process(source: source, derivative: derivative)
                    return ProcessedImageInfo(sourceBytes: info.sourceBytes, pixelWidth: info.pixelWidth, pixelHeight: info.pixelHeight)
                }
            }.value
            var job = try record(pending.jobID)
            job.media.append(asset)
            job.draft.photos.append(DraftPhoto(assetID: asset.id, caption: ""))
            job.pendingImports.removeAll { $0.id == pending.id }
            try save(job)
            importActivity.finish(pending)
            do { try mediaFiles.finish(pending) }
            catch { recoveryMessages.append("Photo is saved; a temporary import journal still needs cleanup. Retry recovery.") }
        } catch { failImport(pending, error: error); throw error }
    }

    func failImport(_ pending: PendingImport, error: any Error) {
        importActivity.finish(pending)
        do {
            var job = try record(pending.jobID)
            if let index = job.pendingImports.firstIndex(where: { $0.id == pending.id }) {
                job.pendingImports[index].failure = "Photo not imported. \(error.localizedDescription)"
                try save(job)
            }
        } catch { recoveryMessages.append("The photo import failed and its status could not be saved. Your pending selection will be reconciled on relaunch.") }
    }

    func cancelPhotoLoad() {
        guard let pending = importActivity.cancelLoading() else { return }
        failImport(pending, error: ScopeError.invalid("Loading canceled. Dismiss this pending selection before choosing again."))
    }

    func dismissImport(jobID: UUID, importID: UUID) throws {
        guard importJobID != jobID else { throw ScopeError.invalid("Wait for the current photo preparation before dismissing it.") }
        var job = try record(jobID)
        guard let pending = job.pendingImports.first(where: { $0.id == importID }) else { return }
        // File cleanup first; failure preserves the explicit pending record for retry.
        try mediaFiles.discard(pending, retaining: job.media)
        job.pendingImports.removeAll { $0.id == importID }
        try save(job)
    }

    func reconcile() {
        guard !isImporting else { return }
        recoveryMessages = []
        if let exportCleanupMessage { recoveryMessages.append(exportCleanupMessage) }
        do { try processDeletions() }
        catch { recoveryMessages.append("Private-file deletion is pending. Unlock the device, free storage if needed and retry recovery. \(error.localizedDescription)") }
        for original in jobs {
            var job = original
            for pending in original.pendingImports {
                do {
                    if let asset = try mediaFiles.recover(pending) {
                        if job.draft.photos.count < 6 {
                            job.media.append(asset); job.draft.photos.append(.init(assetID: asset.id, caption: ""))
                            job.pendingImports.removeAll { $0.id == pending.id }
                        } else if let index = job.pendingImports.firstIndex(where: { $0.id == pending.id }) {
                            job.pendingImports[index].failure = "Photo preparation finished, but this version already has six selected photos. Remove a selected photo, then retry recovery, or dismiss this pending selection."
                        }
                    } else if let index = job.pendingImports.firstIndex(where: { $0.id == pending.id }) {
                        job.pendingImports[index].failure = "Import interrupted or unavailable. Dismiss this selection, then select the photo again. Cloud-only photos may need a connection."
                    }
                } catch { recoveryMessages.append("A pending photo needs attention in \(job.draft.reference.isEmpty ? "an untitled job" : job.draft.reference). \(error.localizedDescription)") }
            }
            do {
                if job != original { try save(job) }
                try mediaFiles.clearCommittedJournals(for: job.media)
            } catch { recoveryMessages.append("Photo recovery could not finish. Existing records were kept. \(error.localizedDescription)") }
        }
    }

    private func processDeletions() throws {
        for task in try context.fetch(FetchDescriptor<DeletionTask>()) {
            // A committed tombstone must never delete files for a still-existing record.
            guard !jobs.contains(where: { $0.id == task.jobID }) else { throw ScopeError.invalid("A deletion task conflicts with an existing job; cleanup stopped.") }
            try mediaFiles.removeJob(task.jobID)
            let exports = exportRoot.appendingPathComponent(task.jobID.uuidString)
            if let target = try ProtectedFiles.cleanupTarget(exports, ancestors: [exportRoot], message: Self.unsafeExportStorageMessage) {
                try FileManager.default.removeItem(at: target)
            }
            do { context.delete(task); try context.save() }
            catch { context.rollback(); throw error }
        }
    }
}
