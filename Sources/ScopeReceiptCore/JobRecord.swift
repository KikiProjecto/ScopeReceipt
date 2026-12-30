import Foundation

public struct JobRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var createdAt: Date
    public var updatedAt: Date
    public var isArchived: Bool
    public var draft: ScopeDraft
    public var media: [MediaAsset]
    public var pendingImports: [PendingImport]
    public private(set) var versions: [ScopeVersion]
    public private(set) var replyNotes: [ExternalReplyNote]

    public init(id: UUID = UUID(), now: Date = Date()) {
        self.id = id; self.createdAt = now; self.updatedAt = now; self.isArchived = false
        self.draft = ScopeDraft(); self.media = []; self.pendingImports = []; self.versions = []; self.replyNotes = []
    }

    public mutating func freeze(now: Date = Date(), assetExists: (MediaAsset) -> Bool) throws -> ScopeVersion {
        _ = try validatedVersionHistory()
        try draft.validateForFreeze()
        guard pendingImports.isEmpty else { throw ScopeError.missing("Finish or dismiss the pending photo imports before freezing.") }
        guard media.count == Set(media.map(\.id)).count else { throw ScopeError.invalid("Duplicate media records need recovery.") }
        let selected = try draft.photos.map { selection -> VersionPhoto in
            guard let asset = media.first(where: { $0.id == selection.assetID }), asset.jobID == id else {
                throw ScopeError.missing("A selected photo has not been committed. Retry its import or remove the selection.")
            }
            try asset.validate()
            guard assetExists(asset) else { throw ScopeError.missing("A selected photo file is unavailable. Unlock the device and retry, or remove it from the draft.") }
            return VersionPhoto(asset: asset, caption: selection.caption)
        }
        guard versions.count < Int.max else { throw ScopeError.invalid("This job has too many versions.") }
        let snapshot = try ScopeVersion(jobID: id, number: versions.count + 1, draft: draft, photos: selected, now: now)
        try snapshot.validate()
        versions.append(snapshot); updatedAt = now
        return snapshot
    }

    @available(*, deprecated, message: "Use recordReply(replyCode:expectedVersionID:choice:channel:note:now:) with the operator-entered code.")
    public mutating func recordReply(versionID: UUID, choice: ReplyChoice, channel: ReplyChannel, note: String, now: Date = Date()) throws {
        let version = try frozenVersion(id: versionID)
        try recordReply(replyCode: version.replyCode, choice: choice, channel: channel, note: note, now: now)
    }

    /// Records a reply only after resolving the operator-entered code by exact
    /// equality against this job's retained frozen versions. Prefix, suffix
    /// and substring matches are deliberately not accepted.
    public mutating func recordReply(replyCode: String, expectedVersionID: UUID? = nil, choice: ReplyChoice, channel: ReplyChannel, note: String, now: Date = Date()) throws {
        let version = try version(forReplyCode: replyCode, expectedVersionID: expectedVersionID)
        replyNotes.append(try ExternalReplyNote(versionID: version.id, choice: choice, channel: channel, note: note, now: now))
        updatedAt = now
    }

    /// Returns one retained version for an exact reply code. Outer whitespace
    /// from a pasted value is ignored; the remaining value must equal the
    /// canonical code, including its version number and uppercase prefix.
    /// A version-specific editor must also supply the ID it opened.
    public func version(forReplyCode code: String, expectedVersionID: UUID? = nil) throws -> ScopeVersion {
        // Foundation's whitespace set also includes the invisible U+200B.
        let padding = CharacterSet.whitespacesAndNewlines.subtracting(CharacterSet(charactersIn: "\u{200B}"))
        let candidate = code.trimmingCharacters(in: padding)
        guard !candidate.isEmpty else {
            throw ScopeError.missing("Enter the exact reply code shown in the frozen customer message.")
        }
        let history = try validatedVersionHistory()
        guard let version = history.first(where: { $0.replyCode == candidate }) else {
            throw ScopeError.missing("No frozen version matches that reply code exactly. Check the version number and code, then try again.")
        }
        if let expectedVersionID, version.id != expectedVersionID {
            throw ScopeError.invalid("That code belongs to another version. Open the matching version to record this reply.")
        }
        return version
    }

    /// Returns a retained version by durable ID after validating its job
    /// relationship. This prevents stale or cross-job IDs from becoming
    /// reply targets.
    public func frozenVersion(id versionID: UUID) throws -> ScopeVersion {
        let history = try validatedVersionHistory()
        guard let version = history.first(where: { $0.id == versionID }) else {
            throw ScopeError.missing("This frozen version is unavailable. Open a retained version of this job.")
        }
        return version
    }

    public func validateIntegrity() throws {
        try draft.validateForSave()
        let mediaIDs = Set(media.map(\.id))
        let pendingIDs = Set(pendingImports.map(\.id))
        guard createdAt.timeIntervalSince1970.isFinite, updatedAt.timeIntervalSince1970.isFinite,
              mediaIDs.count == media.count,
              pendingIDs.count == pendingImports.count, pendingIDs.isDisjoint(with: mediaIDs),
              Set(replyNotes.map(\.id)).count == replyNotes.count else { throw ScopeError.invalid("The stored job needs recovery; it has not been reset.") }
        for asset in media {
            try asset.validate()
            guard asset.jobID == id else { throw ScopeError.invalid("A photo belongs to a different job.") }
        }
        for selection in draft.photos {
            guard media.contains(where: { $0.id == selection.assetID }) else { throw ScopeError.missing("A draft photo reference is missing its durable media record.") }
        }
        for version in try validatedVersionHistory() {
            for photo in version.photos {
                guard media.contains(photo.asset) else { throw ScopeError.invalid("A frozen photo is missing its retained media record.") }
            }
        }
        for item in pendingImports {
            guard item.jobID == id else { throw ScopeError.invalid("A pending import belongs to a different job.") }
            guard item.startedAt.timeIntervalSince1970.isFinite, (item.failure ?? "").count <= 4_000 else {
                throw ScopeError.invalid("A pending import record is inconsistent.")
            }
        }
        for note in replyNotes {
            guard versions.contains(where: { $0.id == note.versionID }), !note.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  note.note.count <= 4_000, note.recordedAt.timeIntervalSince1970.isFinite else { throw ScopeError.invalid("An outside-reply record is inconsistent.") }
        }
    }

    /// Validates the append-only version chain before any lookup or write can
    /// use it. This is deliberately narrower than full job integrity so a
    /// caller can diagnose a draft/media problem without weakening version
    /// association safeguards.
    private func validatedVersionHistory() throws -> [ScopeVersion] {
        var ids = Set<UUID>()
        var replyCodes = Set<String>()
        for (index, version) in versions.enumerated() {
            try version.validate()
            guard version.jobID == id, version.number == index + 1,
                  ids.insert(version.id).inserted,
                  replyCodes.insert(version.replyCode).inserted else {
                throw ScopeError.invalid("The version history is inconsistent or contains a duplicate reply code.")
            }
        }
        return versions
    }
}
