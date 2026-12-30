import Foundation

/// Fixed USD cents. No floating-point, implicit currency conversion or rounding.
public struct Money: Codable, Equatable, Hashable, Sendable {
    public static let maximumCents: Int64 = 10_000_000
    public let cents: Int64

    public init(cents: Int64) throws {
        guard (0...Self.maximumCents).contains(cents) else {
            throw ScopeError.invalid("Enter a nonnegative USD amount no greater than 100,000.00.")
        }
        self.cents = cents
    }

    public static func parse(_ input: String) throws -> Money {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        // Accept the common "1,000" / "1,000.00" grouping shape and the "1,50" decimal-comma
        // mistake. Grouping must be a single ≤3-digit head followed by exactly-3-digit groups;
        // a decimal comma is a ≤2-digit trailing group. Canonical output always uses dots.
        var normalized = text
        if text.contains(",") {
            if let dot = text.firstIndex(of: ".") {
                // Decimal point present: commas may appear only in the integer part.
                let intPart = text[text.startIndex..<dot]
                let fracPart = text[text.index(after: dot)...]
                let groups = intPart.split(separator: ",", omittingEmptySubsequences: false)
                guard !groups.isEmpty, !groups[0].isEmpty,
                      groups.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }),
                      groups[0].count <= 3,
                      groups.dropFirst().allSatisfy({ $0.count == 3 }),
                      (1...2).contains(fracPart.count),
                      fracPart.utf8.allSatisfy({ (48...57).contains($0) }) else {
                    throw ScopeError.invalid(Self.parseHelpText)
                }
                normalized = groups.map(String.init).joined() + "." + fracPart
            } else {
                let groups = text.split(separator: ",", omittingEmptySubsequences: false)
                guard groups.count == 2, !groups[0].isEmpty,
                      groups.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else {
                    throw ScopeError.invalid(Self.parseHelpText)
                }
                if groups[1].count == 3 {
                    guard groups[0].count <= 3 else { throw ScopeError.invalid(Self.parseHelpText) }
                    normalized = groups.map(String.init).joined()
                } else if groups[1].count <= 2 {
                    normalized = "\(groups[0]).\(groups[1])"
                } else {
                    throw ScopeError.invalid(Self.parseHelpText)
                }
            }
        }
        let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), !parts[0].isEmpty,
              parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
              parts.count == 1 || (1...2).contains(parts[1].count),
              let dollars = Int64(parts[0]) else {
            throw ScopeError.invalid(Self.parseHelpText)
        }
        let (whole, overflow) = dollars.multipliedReportingOverflow(by: 100)
        guard !overflow else { throw ScopeError.invalid("That USD amount is too large.") }
        let fraction = parts.count == 2 ? Int64(parts[1])! * (parts[1].count == 1 ? 10 : 1) : 0
        let (total, sumOverflow) = whole.addingReportingOverflow(fraction)
        guard !sumOverflow else { throw ScopeError.invalid("That USD amount is too large.") }
        return try Money(cents: total)
    }

    private static let parseHelpText = "Use USD digits with up to two decimal places, for example 220.00. Thousands grouping like 1,000 is accepted; no currency symbols or other separators."

    public var inputString: String {
        let fraction = cents % 100
        return "\(cents / 100).\(fraction < 10 ? "0" : "")\(fraction)"
    }
    public var formatted: String { "USD \(inputString)" }

    public func adding(_ other: Money) throws -> Money {
        let (total, overflow) = cents.addingReportingOverflow(other.cents)
        guard !overflow, total <= Self.maximumCents else {
            throw ScopeError.invalid("The revised quoted total is too large.")
        }
        return try Money(cents: total)
    }

    private enum CodingKeys: String, CodingKey { case cents }
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(cents: container.decode(Int64.self, forKey: .cents))
    }
}
