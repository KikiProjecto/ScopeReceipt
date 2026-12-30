import Foundation

public struct PendingImport: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let jobID: UUID
    public let origin: MediaOrigin
    public let startedAt: Date
    public var failure: String?

    public init(id: UUID = UUID(), jobID: UUID, origin: MediaOrigin, now: Date = Date()) {
        self.id = id; self.jobID = jobID; self.origin = origin; self.startedAt = now
    }
}
