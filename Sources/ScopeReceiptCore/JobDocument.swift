import Foundation

public struct JobDocument: Codable, Sendable {
    public let schemaVersion: Int
    public let job: JobRecord
    public init(job: JobRecord) { schemaVersion = 1; self.job = job }

    public func encoded() throws -> Data {
        try job.validateIntegrity()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }
    public static func decode(_ data: Data) throws -> JobRecord {
        struct Header: Decodable { let schemaVersion: Int }
        let decoder = JSONDecoder()
        let version = try decoder.decode(Header.self, from: data).schemaVersion
        guard version == 1 else { throw ScopeError.unsupportedSchema(version) }
        let document = try decoder.decode(Self.self, from: data)
        try document.job.validateIntegrity()
        return document.job
    }
}
