import Foundation

/// Session identity prevents a late cloud-picker completion from altering a newer import.
public struct ImportActivity: Sendable {
    public private(set) var current: PendingImport?
    public private(set) var isPreparing = false
    public init() {}
    public mutating func begin(_ pending: PendingImport) throws {
        guard current == nil else { throw ScopeError.invalid("Wait for the current photo preparation to finish.") }
        current = pending; isPreparing = false
    }
    public mutating func startPreparing(_ pending: PendingImport) throws {
        guard !isPreparing, current?.id == pending.id, current?.jobID == pending.jobID else { throw CancellationError() }
        isPreparing = true
    }
    public mutating func cancelLoading() -> PendingImport? {
        guard !isPreparing else { return nil }
        let previous = current
        current = nil
        return previous
    }
    public mutating func finish(_ pending: PendingImport) {
        guard current?.id == pending.id else { return }
        current = nil; isPreparing = false
    }
}
