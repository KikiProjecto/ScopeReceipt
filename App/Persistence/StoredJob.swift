import Foundation
import SwiftData

@Model
final class StoredJob {
    @Attribute(.unique) var id: UUID
    var updatedAt: Date
    var payload: Data

    init(id: UUID, updatedAt: Date, payload: Data) {
        self.id = id; self.updatedAt = updatedAt; self.payload = payload
    }
}

/// Committed in the same save as job deletion; filesystem cleanup is retried on launch.
@Model
final class DeletionTask {
    @Attribute(.unique) var jobID: UUID
    init(jobID: UUID) { self.jobID = jobID }
}
