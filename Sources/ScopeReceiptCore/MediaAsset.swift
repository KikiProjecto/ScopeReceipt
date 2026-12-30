import Foundation

public enum MediaOrigin: String, Codable, Sendable { case camera, photoLibrary, files }

public struct MediaAsset: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let jobID: UUID
    public let origin: MediaOrigin
    public let sourcePath: String
    public let derivativePath: String
    public let importedAt: Date
    public let sourceBytes: Int64
    public let pixelWidth: Int
    public let pixelHeight: Int

    public init(id: UUID, jobID: UUID, origin: MediaOrigin, sourcePath: String, derivativePath: String,
                importedAt: Date, sourceBytes: Int64, pixelWidth: Int, pixelHeight: Int) {
        self.id = id; self.jobID = jobID; self.origin = origin
        self.sourcePath = sourcePath; self.derivativePath = derivativePath; self.importedAt = importedAt
        self.sourceBytes = sourceBytes; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight
    }

    public func validate() throws {
        let prefix = "\(jobID.uuidString)/\(id.uuidString)"
        guard sourcePath == "\(prefix)/source", derivativePath == "\(prefix)/share.jpg",
              (1...20 * 1_024 * 1_024).contains(sourceBytes), pixelWidth > 0, pixelHeight > 0,
              pixelWidth <= 40_000_000, pixelHeight <= 40_000_000,
              Int64(pixelWidth) * Int64(pixelHeight) <= 40_000_000,
              importedAt.timeIntervalSince1970.isFinite else {
            throw ScopeError.invalid("A photo record is invalid. Keep the record and retry or remove the affected selection.")
        }
    }
}

public struct DraftPhoto: Codable, Equatable, Identifiable, Sendable {
    public var assetID: UUID
    public var caption: String
    public var id: UUID { assetID }
    public init(assetID: UUID, caption: String) { self.assetID = assetID; self.caption = caption }
}

public struct VersionPhoto: Codable, Equatable, Identifiable, Sendable {
    public let asset: MediaAsset
    public let caption: String
    public var id: UUID { asset.id }
    public init(asset: MediaAsset, caption: String) { self.asset = asset; self.caption = caption }
}
