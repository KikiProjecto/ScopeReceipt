import Foundation
import Testing
@testable import ScopeReceiptCore

struct IntegrityRegressionTests {
    @Test func pendingImportBlocksVersionAndZeroStillRequiresExplicitAmount() throws {
        var job = try validJob()
        let pending = PendingImport(jobID: job.id, origin: .photoLibrary)
        job.pendingImports = [pending]
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
        #expect(job.versions.isEmpty)
        job.pendingImports = []
        job.draft.extraCharge = try Money(cents: 0)
        job.draft.extraMinutes = 0
        #expect(try job.freeze(assetExists: { _ in true }).revisedQuote.cents == 22_000)
    }

    @Test func draftRemovalDoesNotRemoveHistoricalPhoto() throws {
        var job = try validJob()
        let asset = sampleAsset(jobID: job.id)
        job.media = [asset]
        job.draft.photos = [.init(assetID: asset.id, caption: "Retained")]
        let version = try job.freeze(assetExists: { _ in true })
        job.draft.photos = []
        try job.validateIntegrity()
        #expect(job.versions[0] == version)
        #expect(job.media == [asset])
    }

    @Test func malformedDecodedVersionCannotPassIntegrity() throws {
        var job = try validJob()
        _ = try job.freeze(assetExists: { _ in true })
        var object = try #require(JSONSerialization.jsonObject(with: JobDocument(job: job).encoded()) as? [String: Any])
        var record = try #require(object["job"] as? [String: Any])
        var versions = try #require(record["versions"] as? [[String: Any]])
        versions[0]["revisedQuote"] = ["cents": 1]
        record["versions"] = versions; object["job"] = record
        let bytes = try JSONSerialization.data(withJSONObject: object)
        #expect(throws: (any Error).self) { try JobDocument.decode(bytes) }
    }

    @Test func wrongSchemaOrCorruptBytesAreNeverTreatedAsEmptyJob() {
        for input in ["{}", "{\"schemaVersion\":2}", "not JSON", "{\"schemaVersion\":1,\"job\":{}}"] {
            #expect(throws: (any Error).self) { try JobDocument.decode(Data(input.utf8)) }
        }
    }

    @Test func exportFiltersNotesFromOtherVersions() throws {
        var job = try validJob()
        let first = try job.freeze(assetExists: { _ in true })
        try job.recordReply(replyCode: first.replyCode, choice: .originalScope, channel: .phone, note: "Old version only")
        job.draft.extraCharge = try Money.parse("50")
        let second = try job.freeze(assetExists: { _ in true })
        let text = String(decoding: try ReceiptExport(version: second, notes: job.replyNotes).encoded(), as: UTF8.self)
        #expect(!text.contains("Old version only"))
        #expect(text.contains("Operator-recorded"))
    }

    @Test func absurdMediaDimensionRecordsRejectWithoutOverflow() {
        let base = sampleAsset(jobID: UUID())
        let asset = MediaAsset(id: base.id, jobID: base.jobID, origin: base.origin, sourcePath: base.sourcePath,
                               derivativePath: base.derivativePath, importedAt: base.importedAt, sourceBytes: 1,
                               pixelWidth: Int.max, pixelHeight: Int.max)
        #expect(throws: (any Error).self) { try asset.validate() }
    }

    @Test func pendingImportIntegrityRejectsNonFiniteDateAndOversizedFailure() throws {
        var job = try validJob()
        var pending = PendingImport(jobID: job.id, origin: .photoLibrary, now: Date(timeIntervalSince1970: .nan))
        job.pendingImports = [pending]
        #expect(throws: (any Error).self) { try job.validateIntegrity() }
        pending = PendingImport(jobID: job.id, origin: .photoLibrary)
        pending.failure = String(repeating: "x", count: 4_001)
        job.pendingImports = [pending]
        #expect(throws: (any Error).self) { try job.validateIntegrity() }
        pending.failure = String(repeating: "x", count: 4_000)
        job.pendingImports = [pending]
        try job.validateIntegrity()
    }

    @Test func pendingImportCannotReuseCommittedMediaID() throws {
        var job = try validJob()
        let asset = sampleAsset(jobID: job.id)
        job.media = [asset]
        job.pendingImports = [PendingImport(id: asset.id, jobID: job.id, origin: .files)]
        #expect(throws: (any Error).self) { try job.validateIntegrity() }
    }
}
