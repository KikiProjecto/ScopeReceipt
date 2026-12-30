import Foundation

public struct ScopeDraft: Codable, Equatable, Sendable {
    public var reference = ""
    public var customerName = ""
    public var baseline = ""
    public var unexpectedCondition = ""
    public var extraWork = ""
    public var exclusions = ""
    public var originalQuote: Money?
    public var extraCharge: Money?
    public var extraMinutes = 0
    public var photos: [DraftPhoto] = []

    public init() {}

    /// A safe starting point for another visit. Only reusable scope wording carries over;
    /// identity, visit-specific observations, pricing, timing and media start empty.
    public func startingPointForNewJob() -> ScopeDraft {
        var draft = ScopeDraft()
        draft.baseline = baseline
        draft.exclusions = exclusions
        return draft
    }

    public func validateForSave() throws {
        let fields: [(String, String, Int)] = [
            ("Job reference", reference, 80), ("Customer display name", customerName, 160),
            ("Original scope", baseline, 4_000), ("Unexpected condition", unexpectedCondition, 4_000),
            ("Additional work", extraWork, 2_000), ("Original-scope exclusions", exclusions, 2_000)
        ]
        for (name, value, limit) in fields where value.count > limit {
            throw ScopeError.invalid("\(name) is limited to \(limit) characters. Nothing has been truncated.")
        }
        guard (0...1_440).contains(extraMinutes) else {
            throw ScopeError.invalid("Estimated additional time must be 0–1,440 whole minutes.")
        }
        guard photos.count <= 6, Set(photos.map(\.assetID)).count == photos.count else {
            throw ScopeError.invalid("Select at most six distinct photos per version.")
        }
        guard photos.allSatisfy({ $0.caption.count <= 500 }) else {
            throw ScopeError.invalid("Each photo caption is limited to 500 characters.")
        }
        if let originalQuote, let extraCharge { _ = try originalQuote.adding(extraCharge) }
    }

    public func validateForFreeze() throws {
        try validateForSave()
        for (name, value) in [("Job reference", reference), ("Original scope", baseline),
                              ("Unexpected condition", unexpectedCondition), ("Additional work", extraWork),
                              ("Original-scope exclusions", exclusions)] {
            guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ScopeError.missing("Add \(name.lowercased()) before freezing this version.")
            }
        }
        guard originalQuote != nil, extraCharge != nil else {
            throw ScopeError.missing("Enter both original quote and additional price, including zero where appropriate.")
        }
    }
}
