import Foundation

/// A new request for the latest frozen version, never a record of an answer.
/// The short reference is for conversation matching, not identity or authentication.
public struct CustomerRequest: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let text: String

    public init(job: JobRecord, versionID: UUID) throws {
        // Resolve through the same validated append-only history used for
        // reply-code matching before deciding whether this is the latest.
        let version = try job.frozenVersion(id: versionID)
        guard job.versions.last?.id == version.id else {
            throw ScopeError.invalid("Open the latest frozen version to prepare a customer message. Earlier versions are still available for records.")
        }
        let content = version.content
        // Keep labels and both totals intact. Reject rather than abbreviate long fields.
        let fields = [content.baseline, content.unexpectedCondition, content.extraWork, content.exclusions]
        var remaining = 16_000
        for field in fields {
            let count = field.utf16.prefix(remaining + 1).count
            guard count <= remaining else {
                throw ScopeError.invalid("Scope text is too long for a message. Nothing was cut. Shorten the draft and freeze a new version.")
            }
            remaining -= count
        }
        id = version.id
        text = """
        Scope request · \(version.replyCode)
        Original (\(version.originalQuote.formatted)): \(content.baseline)
        On arrival: \(content.unexpectedCondition)

        A — Add work: \(content.extraWork)
        Add \(version.extraCharge.formatted), estimated \(content.extraMinutes) extra minutes. Total: \(version.revisedQuote.formatted).

        B — Keep original scope. Excluded: \(content.exclusions)
        No extra work. Total: \(version.originalQuote.formatted).

        Please reply with \(version.replyCode) and A, B or “contact me first”. No reply is not approval. This is a quote, not an invoice.
        """
    }
}
