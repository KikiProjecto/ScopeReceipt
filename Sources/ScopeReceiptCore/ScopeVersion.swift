import Foundation

public struct ScopeVersion: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let jobID: UUID
    public let number: Int
    public let createdAt: Date
    public let content: ScopeDraft
    public let originalQuote: Money
    public let extraCharge: Money
    public let revisedQuote: Money
    public let photos: [VersionPhoto]

    /// A short, human-readable code for matching an outside reply to this
    /// exact frozen version. Keep this format stable for messages already sent:
    /// V + decimal version number + hyphen + first eight uppercase UUID digits.
    /// It is not authentication or proof of identity.
    public var replyCode: String { "V\(number)-\(id.uuidString.prefix(8))" }

    /// Compatibility spelling used by the first Stage A source release.
    @available(*, deprecated, renamed: "replyCode")
    public var requestReference: String { replyCode }

    init(jobID: UUID, number: Int, draft: ScopeDraft, photos: [VersionPhoto], now: Date) throws {
        try draft.validateForFreeze()
        guard let original = draft.originalQuote, let extra = draft.extraCharge else {
            throw ScopeError.missing("Both quoted amounts are required.")
        }
        self.id = UUID(); self.jobID = jobID; self.number = number; self.createdAt = now
        self.content = draft; self.originalQuote = original; self.extraCharge = extra
        self.revisedQuote = try original.adding(extra); self.photos = photos
    }

    public func validate() throws {
        try content.validateForFreeze()
        guard number > 0, createdAt.timeIntervalSince1970.isFinite,
              content.originalQuote == originalQuote, content.extraCharge == extraCharge,
              try originalQuote.adding(extraCharge) == revisedQuote,
              photos.count == content.photos.count else {
            throw ScopeError.invalid("This frozen version is inconsistent. Keep the stored data and contact support before using it.")
        }
        for (photo, selection) in zip(photos, content.photos) {
            try photo.asset.validate()
            guard photo.asset.jobID == jobID, photo.id == selection.assetID, photo.caption == selection.caption else {
                throw ScopeError.invalid("This version's photo record does not match its frozen selection.")
            }
        }
    }
}
