import Foundation
import Testing
@testable import ScopeReceiptCore

struct CustomerRequestTests {
    @Test func messageUsesFrozenPricesAndBothOptionsWithoutChangingHistory() throws {
        var job = try validJob()
        let version = try job.freeze { _ in true }
        job.draft.extraCharge = try Money.parse("88")
        job.draft.extraWork = "Unreviewed edits"
        let before = job
        let request = try CustomerRequest(job: job, versionID: version.id)
        #expect(request.id == version.id)
        #expect(request.text.contains("V1-\(version.id.uuidString.prefix(8))"))
        #expect(request.text.contains("Original (USD 220.00): \(version.content.baseline)"))
        #expect(request.text.contains("On arrival: \(version.content.unexpectedCondition)"))
        #expect(request.text.contains("A — Add work: Clean the oven interior."))
        #expect(request.text.contains("Add USD 45.00, estimated 30 extra minutes. Total: USD 265.00."))
        #expect(request.text.contains("B — Keep original scope. Excluded: Oven interior remains excluded."))
        #expect(request.text.contains("No extra work. Total: USD 220.00."))
        #expect(request.text.contains("contact me first"))
        #expect(request.text.contains("No reply is not approval"))
        #expect(!request.text.contains("Unreviewed"))
        #expect(job == before)
    }

    @Test func requestOmitsPrivateFieldsEvenAfterAnOutsideReply() throws {
        var job = try validJob()
        let asset = sampleAsset(jobID: job.id)
        job.media = [asset]
        job.draft.photos = [DraftPhoto(assetID: asset.id, caption: "Private caption")]
        let v = try job.freeze { _ in true }
        let before = try CustomerRequest(job: job, versionID: v.id)
        try job.recordReply(replyCode: v.replyCode, choice: .contactFirst, channel: .email, note: "Private operator note")
        let after = try CustomerRequest(job: job, versionID: v.id)
        #expect(after == before)
        for field in [v.content.reference, v.content.customerName, job.id.uuidString, v.id.uuidString,
                      asset.id.uuidString, "Private", "share.jpg", "Email"] {
            #expect(!after.text.contains(field))
        }
    }

    @Test func staleMissingAndForeignVersionsCannotBecomeNewRequests() throws {
        var job = try validJob()
        #expect(throws: ScopeError.self) { try CustomerRequest(job: job, versionID: UUID()) }
        let old = try job.freeze { _ in true }
        var other = try validJob()
        let foreign = try other.freeze { _ in true }
        #expect(throws: ScopeError.self) { try CustomerRequest(job: job, versionID: foreign.id) }
        let latest = try job.freeze { _ in true }
        #expect(throws: ScopeError.self) { try CustomerRequest(job: job, versionID: old.id) }
        #expect(try CustomerRequest(job: job, versionID: latest.id).text.contains("V2-"))
        #expect(job.versions.first == old)
    }

    @Test func replyCodeLookupRequiresOneExactRetainedVersion() throws {
        var job = try validJob()
        let first = try job.freeze { _ in true }
        let code = first.requestReference

        #expect(try job.version(forReplyCode: code) == first)
        #expect(try job.version(forReplyCode: "  \(code) \n") == first)
        #expect(throws: ScopeError.self) {
            try job.version(forReplyCode: "\(code)-extra")
        }
        #expect(throws: ScopeError.self) {
            try job.version(forReplyCode: String(code.dropLast()))
        }
        #expect(throws: ScopeError.self) {
            try job.version(forReplyCode: code.lowercased())
        }

        try job.recordReply(replyCode: code, choice: .originalScope, channel: .phone, note: "Exact code")
        #expect(job.replyNotes.first?.versionID == first.id)
    }

    @Test func replyCodeRecordingRejectsForeignCodeWithoutChangingHistory() throws {
        var job = try validJob()
        let first = try job.freeze { _ in true }
        var other = try validJob()
        let foreign = try other.freeze { _ in true }
        let beforeVersions = job.versions

        #expect(throws: ScopeError.self) {
            try job.recordReply(replyCode: foreign.requestReference, choice: .contactFirst, channel: .other, note: "Wrong job")
        }
        #expect(job.versions == beforeVersions)
        #expect(job.replyNotes.isEmpty)
        #expect(try job.frozenVersion(id: first.id) == first)
    }

    @Test func zeroIsExplicitAndMultilineScopeIsNotAbbreviated() throws {
        var job = try validJob()
        job.draft.extraCharge = try Money.parse("0")
        job.draft.extraMinutes = 0
        job.draft.extraWork = "Kitchen\nCafé counter · 清掃"
        let v = try job.freeze { _ in true }
        let text = try CustomerRequest(job: job, versionID: v.id).text
        #expect(text.contains(v.content.extraWork))
        #expect(text.contains("Add USD 0.00, estimated 0 extra minutes. Total: USD 220.00."))
    }

    @Test func pathologicalCombiningMarksFailWithoutCuttingTheQuote() throws {
        var job = try validJob()
        job.draft.exclusions = "A" + String(repeating: "\u{0301}", count: 16_001)
        let v = try job.freeze { _ in true }
        #expect(throws: ScopeError.self) { try CustomerRequest(job: job, versionID: v.id) }
        #expect(job.versions.first?.content.exclusions == job.draft.exclusions)
    }
}
