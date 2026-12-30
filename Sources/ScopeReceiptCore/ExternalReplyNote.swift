import Foundation

public enum ReplyChoice: String, CaseIterable, Codable, Sendable {
    case additionalWork, originalScope, contactFirst
    public var title: String {
        switch self {
        case .additionalWork: "Additional work requested"
        case .originalScope: "Original scope requested"
        case .contactFirst: "Do not proceed / contact first"
        }
    }
}

public enum ReplyChannel: String, CaseIterable, Codable, Sendable {
    case phone, textMessage, email, inPerson, other
    public var title: String {
        switch self {
        case .phone: "Phone call"
        case .textMessage: "Text message"
        case .email: "Email"
        case .inPerson: "In person"
        case .other: "Other"
        }
    }
}

public struct ExternalReplyNote: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let versionID: UUID
    public let choice: ReplyChoice
    public let channel: ReplyChannel
    public let note: String
    public let recordedAt: Date
    public var provenance: String { "Operator-recorded. Not independently verified." }

    init(versionID: UUID, choice: ReplyChoice, channel: ReplyChannel, note: String, now: Date) throws {
        guard !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, note.count <= 4_000,
              now.timeIntervalSince1970.isFinite else {
            throw ScopeError.invalid("Add an outside-reply note of 1–4,000 characters. This is your record, not independently verified approval.")
        }
        self.id = UUID(); self.versionID = versionID; self.choice = choice
        self.channel = channel; self.note = note; self.recordedAt = now
    }
}
