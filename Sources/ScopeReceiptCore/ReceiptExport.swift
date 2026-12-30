import Foundation

public struct ReceiptExport: Encodable, Sendable {
    public let schemaVersion: Int = 1
    public let currency: String = "USD"
    public let exportedAt: Date
    public let timestampBasis: String = "Device-reported times; not independently verified."
    public let limitations: String = "Structured export, not a restore or backup archive. No proof of delivery, identity, legal enforceability or payment. Source images may contain private metadata and are not included."
    public let decisionProvenance: String = "Operator-recorded. Not independently verified. No remote approval service exists in Stage A."
    public let version: ScopeVersion
    public let outsideReplyNotes: [ExternalReplyNote]

    public init(version: ScopeVersion, notes: [ExternalReplyNote], exportedAt: Date = Date()) throws {
        try version.validate()
        self.version = version; self.outsideReplyNotes = notes.filter { $0.versionID == version.id }
        self.exportedAt = exportedAt
    }
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
