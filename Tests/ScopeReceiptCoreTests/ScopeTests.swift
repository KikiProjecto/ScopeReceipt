import Foundation
import Testing
@testable import ScopeReceiptCore

func validJob() throws -> JobRecord {
    var job = JobRecord()
    job.draft.reference = "MOVE-027 · synthetic"
    job.draft.customerName = "Sample customer"
    job.draft.baseline = "Move-out clean. Oven interior is not included."
    job.draft.unexpectedCondition = "Oven buildup needs extra time."
    job.draft.extraWork = "Clean the oven interior."
    job.draft.exclusions = "Oven interior remains excluded."
    job.draft.originalQuote = try Money.parse("220")
    job.draft.extraCharge = try Money.parse("45")
    job.draft.extraMinutes = 30
    return job
}

func sampleAsset(jobID: UUID, id: UUID = UUID()) -> MediaAsset {
    MediaAsset(id: id, jobID: jobID, origin: .files,
               sourcePath: "\(jobID.uuidString)/\(id.uuidString)/source",
               derivativePath: "\(jobID.uuidString)/\(id.uuidString)/share.jpg",
               importedAt: Date(timeIntervalSince1970: 1_700_000_000), sourceBytes: 1024,
               pixelWidth: 800, pixelHeight: 600)
}

struct ScopeTests {
    @Test func emptyDraftIsSavableButNotFreezable() throws {
        var job = JobRecord()
        try job.draft.validateForSave()
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
    }

    @Test func similarRequestStartingPointCopiesOnlyReusableScopeText() throws {
        var source = try validJob().draft
        source.photos = [.init(assetID: UUID(), caption: "Sensitive arrival detail")]
        let fresh = source.startingPointForNewJob()

        #expect(fresh.reference.isEmpty)
        #expect(fresh.customerName.isEmpty)
        #expect(fresh.baseline == source.baseline)
        #expect(fresh.exclusions == source.exclusions)
        #expect(fresh.unexpectedCondition.isEmpty)
        #expect(fresh.extraWork.isEmpty)
        #expect(fresh.originalQuote == nil)
        #expect(fresh.extraCharge == nil)
        #expect(fresh.extraMinutes == 0)
        #expect(fresh.photos.isEmpty)
        try fresh.validateForSave()
    }

    @Test func snapshotDoesNotChangeAndNotesStayOnOriginalVersion() throws {
        var job = try validJob()
        let first = try job.freeze(assetExists: { _ in true })
        try job.recordReply(replyCode: first.replyCode, choice: .additionalWork, channel: .phone, note: "Reported by operator.")
        job.draft.extraCharge = try Money.parse("55")
        let next = try job.freeze(assetExists: { _ in true })
        #expect(first.revisedQuote.cents == 26_500)
        #expect(next.revisedQuote.cents == 27_500)
        #expect(next.number == 2)
        #expect(next.id != first.id)
        #expect(job.versions[0] == first)
        #expect(job.replyNotes.count == 1)
        #expect(job.replyNotes.first?.versionID == first.id)
        #expect(job.replyNotes.first?.provenance == "Operator-recorded. Not independently verified.")
    }

    @Test func captionOrderAndMediaAreFrozen() throws {
        var job = try validJob()
        let a = sampleAsset(jobID: job.id), b = sampleAsset(jobID: job.id)
        job.media = [a, b]
        job.draft.photos = [.init(assetID: a.id, caption: "Before"), .init(assetID: b.id, caption: "Second")]
        let first = try job.freeze(assetExists: { _ in true })
        job.draft.photos.reverse()
        job.draft.photos[0].caption = "Changed"
        let second = try job.freeze(assetExists: { _ in true })
        #expect(first.photos.map(\.id) == [a.id, b.id])
        #expect(first.photos[1].caption == "Second")
        #expect(second.photos[0].caption == "Changed")
    }

    @Test func missingUncommittedCrossJobOrDuplicatePhotoBlocksFreeze() throws {
        var job = try validJob()
        let asset = sampleAsset(jobID: job.id)
        job.media = [asset]
        job.draft.photos = [.init(assetID: asset.id, caption: "Selected")]
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in false }) }
        #expect(job.versions.isEmpty)
        job.draft.photos.append(job.draft.photos[0])
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
        job.draft.photos = [.init(assetID: UUID(), caption: "Not durable")]
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
        let foreign = sampleAsset(jobID: UUID())
        job.media = [foreign]
        job.draft.photos = [.init(assetID: foreign.id, caption: "Wrong job")]
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
    }

    @Test func graphemeLimitsAndDurationAreExact() throws {
        var draft = ScopeDraft()
        draft.reference = String(repeating: "👩🏽‍🔧", count: 80)
        draft.baseline = String(repeating: "é", count: 4_000)
        draft.extraWork = String(repeating: "a", count: 2_000)
        draft.exclusions = String(repeating: "b", count: 2_000)
        draft.extraMinutes = 1_440
        try draft.validateForSave()
        draft.reference += "a"
        #expect(throws: (any Error).self) { try draft.validateForSave() }
        draft.reference = "Valid"
        draft.extraMinutes = -1
        #expect(throws: (any Error).self) { try draft.validateForSave() }
        draft.extraMinutes = 1_441
        #expect(throws: (any Error).self) { try draft.validateForSave() }
        draft.extraMinutes = 0
        draft.photos = [.init(assetID: UUID(), caption: String(repeating: "z", count: 501))]
        #expect(throws: (any Error).self) { try draft.validateForSave() }
    }

    @Test func notesRequireExistingVersionAndChoiceIsExplicit() throws {
        var job = try validJob()
        #expect(throws: (any Error).self) {
            try job.recordReply(replyCode: "V1-00000000", choice: .originalScope, channel: .textMessage, note: "Text")
        }
        let version = try job.freeze(assetExists: { _ in true })
        #expect(throws: (any Error).self) {
            try job.recordReply(replyCode: version.replyCode, choice: .contactFirst, channel: .other, note: " ")
        }
        try job.recordReply(replyCode: version.replyCode, choice: .contactFirst, channel: .other, note: "Asked to call before work.")
        #expect(job.replyNotes[0].choice == .contactFirst)
    }

    @Test func jsonRoundTripAndExportKeepProvenance() throws {
        var job = try validJob()
        let version = try job.freeze(assetExists: { _ in true })
        try job.recordReply(replyCode: version.replyCode, choice: .additionalWork, channel: .inPerson, note: "Operator heard a reply.")
        let data = try JSONEncoder().encode(job)
        let decoded = try JSONDecoder().decode(JobRecord.self, from: data)
        try decoded.validateIntegrity()
        #expect(decoded == job)
        let receipt = try ReceiptExport(version: version, notes: job.replyNotes)
        let object = try #require(JSONSerialization.jsonObject(with: receipt.encoded()) as? [String: Any])
        #expect(object["schemaVersion"] as? Int == 1)
        let text = String(decoding: try receipt.encoded(), as: UTF8.self)
        #expect(text.contains("Not independently verified"))
        #expect(text.contains("not a restore"))
        #expect(text.contains("USD"))
    }

    @Test func tooManyPhotosAndUnknownSchemaAreRejected() throws {
        var job = try validJob()
        job.media = (0..<7).map { _ in sampleAsset(jobID: job.id) }
        job.draft.photos = job.media.map { .init(assetID: $0.id, caption: "") }
        #expect(throws: (any Error).self) { try job.freeze(assetExists: { _ in true }) }
        let data = Data("{\"schemaVersion\":99}".utf8)
        #expect(throws: (any Error).self) { try JobDocument.decode(data) }
    }
}
