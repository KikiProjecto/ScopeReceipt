import Foundation
import Testing
@testable import ScopeReceiptCore

struct ImportActivityTests {
    @Test func staleCompletionCannotClearNewSession() throws {
        var activity = ImportActivity()
        let a = PendingImport(jobID: UUID(), origin: .photoLibrary)
        let b = PendingImport(jobID: a.jobID, origin: .files)
        try activity.begin(a)
        #expect(activity.cancelLoading()?.id == a.id)
        try activity.begin(b)
        activity.finish(a)
        #expect(activity.current?.id == b.id)
        try activity.startPreparing(b)
        #expect(activity.cancelLoading() == nil)
        activity.finish(b)
        #expect(activity.current == nil)
    }
    @Test func oldLoadAndConcurrentStartAreRejected() throws {
        var activity = ImportActivity()
        let a = PendingImport(jobID: UUID(), origin: .photoLibrary)
        let b = PendingImport(jobID: UUID(), origin: .camera)
        try activity.begin(a)
        #expect(throws: (any Error).self) { try activity.begin(b) }
        _ = activity.cancelLoading()
        try activity.begin(b)
        #expect(throws: (any Error).self) { try activity.startPreparing(a) }
        #expect(activity.current?.id == b.id)
    }
    @Test func duplicateStartForSamePendingIsRejectedWhilePreparing() throws {
        var activity = ImportActivity()
        let pending = PendingImport(jobID: UUID(), origin: .photoLibrary)
        try activity.begin(pending)
        try activity.startPreparing(pending)
        #expect(throws: CancellationError.self) { try activity.startPreparing(pending) }
        #expect(activity.isPreparing)
        #expect(activity.cancelLoading() == nil)
        activity.finish(pending)
        #expect(activity.current == nil)
        #expect(!activity.isPreparing)
    }
}
