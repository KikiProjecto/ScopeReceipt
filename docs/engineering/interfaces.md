# Stage A integration contract

Package module `ScopeReceiptCore` (Foundation-only), Swift6 / iOS18. Parent owns these declarations; workers consume, never edit.

```swift
public struct Money: Codable, Equatable, Hashable, Sendable {
    public static let maximumCents: Int64 // 10_000_000 = USD 100,000.00
    public let cents: Int64 // 0...maximumCents, enforced by init and decoding
    public init(cents: Int64) throws
    public static func parse(_ input: String) throws -> Money
    public var formatted: String { get } // USD 220.00, locale-independent
    public var inputString: String { get } // canonical dot + two digits; 1,234.5 -> "1234.50"
    public func adding(_ other: Money) throws -> Money // exact cents; rejects totals above maximumCents
}
public enum MediaOrigin: String, Codable, Sendable { case camera, photoLibrary, files }
public struct MediaAsset: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let jobID: UUID
    public let origin: MediaOrigin
    public let sourcePath: String // UUID-only relative file path
    public let derivativePath: String
    public let importedAt: Date // device-reported
    public let sourceBytes: Int64
    public let pixelWidth: Int
    public let pixelHeight: Int
}
public struct DraftPhoto: Codable, Equatable, Identifiable, Sendable {
    public var assetID: UUID
    public var caption: String
    public var id: UUID { assetID }
}
public struct ScopeDraft: Codable, Equatable, Sendable {
    public var reference, customerName, baseline, unexpectedCondition, extraWork, exclusions: String
    public var originalQuote, extraCharge: Money?
    public var extraMinutes: Int
    public var photos: [DraftPhoto]
    public init() // empty fields, no prices, zero minutes
    public func validateForSave() throws
}
public struct VersionPhoto: Codable, Equatable, Identifiable, Sendable {
    public let asset: MediaAsset
    public let caption: String
    public var id: UUID { asset.id }
}
public struct ScopeVersion: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let jobID: UUID
    public let number: Int
    public let createdAt: Date
    public let content: ScopeDraft
    public let originalQuote, extraCharge, revisedQuote: Money
    public let photos: [VersionPhoto]
}
public enum ReplyChoice: String, CaseIterable, Codable, Sendable {
    case additionalWork, originalScope, contactFirst
    public var title: String { get }
}
public enum ReplyChannel: String, CaseIterable, Codable, Sendable {
    case phone, textMessage, email, inPerson, other
    public var title: String { get }
}
public struct ExternalReplyNote: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let versionID: UUID
    public let choice: ReplyChoice
    public let channel: ReplyChannel
    public let note: String
    public let recordedAt: Date
    public var provenance: String { get } // Operator-recorded. Not independently verified.
}
public struct JobRecord: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var createdAt, updatedAt: Date
    public var isArchived: Bool
    public var draft: ScopeDraft
    public var media: [MediaAsset]
    public var pendingImports: [PendingImport]
    public private(set) var versions: [ScopeVersion]
    public private(set) var replyNotes: [ExternalReplyNote]
    public init(id: UUID = UUID(), now: Date = Date())
    public mutating func freeze(now: Date = Date(), assetExists: (MediaAsset) -> Bool) throws -> ScopeVersion
    public var replyCode: String { get } // immutable, version-specific matching code
    @available(*, deprecated, message: "Use recordReply(replyCode:choice:channel:note:now:).")
    public mutating func recordReply(versionID: UUID, choice: ReplyChoice, channel: ReplyChannel, note: String, now: Date = Date()) throws
    public mutating func recordReply(replyCode: String, choice: ReplyChoice, channel: ReplyChannel, note: String, now: Date = Date()) throws
    public func version(forReplyCode code: String) throws -> ScopeVersion
}
```

`Money.parse` trims surrounding whitespace and accepts plain digits (`220`, `220.0`, `220.00`), strict thousands grouping (`1,000`, `100,000`, `1,000.00`), decimal-comma forms (`1,50`, `0,25`, `1234,50`, `100000,00`) and grouped amounts with a decimal point (`1,234.5`). Grouping is a single 1–3 digit head followed by exactly-3-digit groups; at most two fraction digits are allowed; grouped+decimal with one or two fraction digits is accepted intentionally. Symbols, signs, exponents, internal spaces and malformed grouping throw `ScopeError.invalid` with `parseHelpText`. Values above `maximumCents` throw `"Enter a nonnegative USD amount no greater than 100,000.00."`; arithmetic overflow during parse throws `"That USD amount is too large."`. `adding` throws `"The revised quoted total is too large."` when the arithmetic overflows or when the sum exceeds `maximumCents`. Decoding validates through `init(cents:)`.

## Media worker produces (App/Media only)
```swift
struct ImageInfo: Sendable { let sourceBytes: Int64; let pixelWidth: Int; let pixelHeight: Int }
enum ImageProcessor {
    static func process(source: URL, derivative: URL) throws -> ImageInfo
}
struct ImportedPhotoFile: Transferable, Sendable {
    let url: URL // copied app temp file, caller removes after import
}
@MainActor struct CameraPicker: UIViewControllerRepresentable {
    let completion: (Result<URL, Error>) -> Void
    // imagePicker cancel returns a cancellation error; no success claim
}
```
ImageProcessor validates still JPEG/PNG/HEIC only, ≤20MiB and ≤40MP, re-encodes a correctly oriented JPEG ≤2,000px long edge. Never copies source GPS/EXIF into derivative. Files at provided destination must not exist; errors leave no partial derivative. FileRepresentation copies a size-bounded file without whole-file Data loading. Camera uses original image bytes when available, otherwise explicitly generated JPEG imported source (no certified-original claim). No network or location/mic permission. Core model source in Sources may arrive while worker runs; contract above is authority until then.

## Export worker produces (App/Export only)
```swift
@MainActor enum ReceiptPDFRenderer {
    static func render(version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, to destination: URL) throws
}
@MainActor enum ExportCoordinator {
    static func preparePDF(version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, exportRoot: URL) throws -> URL
    static func prepareJSON(version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, exportRoot: URL) throws -> URL
}
@MainActor struct ActivitySheet: UIViewControllerRepresentable {
    let items: [URL]
    let completion: () -> Void // invoked on completion/cancel, no delivery inference
}
```
Core also provides `ReceiptExport.init(version: ScopeVersion, notes: [ExternalReplyNote], exportedAt: Date = Date()) throws`, `.encoded() throws -> Data`; it filters/validates exact-version notes and carries schemaVersion1, provenance/limitations. JSON contains structured snapshot, no embedded source bytes, not a restore archive. Export must verify every selected derivative exists/readable before writing JSON/PDF, safe UUID-derived names, metadata-stripped derivative images only. Fail not omit missing photos. PDF paginate long text using TextKit/CoreText, forward progress even long Unicode/unbroken tokens, visible device times, two totals/choices and operator provenance. Never show verified customer approval. Use .complete file protection and atomic publication, no stale partial export on failure; retain prepared files for share sheet until next launch purge. No share completion state modifies JobRecord.

Derivative metadata is governed by portable `DerivativeImageMetadataPolicy` in `ScopeReceiptCore`. Its `rejectedKeyNames` set (`8BIM`, `CIFF`, `DNG`, `ExifAux`, `GPS`, `IPTC`, and the `MakerApple`/`MakerCanon`/`MakerNikon`/`MakerMinolta`/`MakerFuji`/`MakerOlympus`/`MakerPentax` dictionaries) fails a derivative if present at top level. `allowedTIFFFields` is exactly Orientation, XResolution, YResolution and ResolutionUnit; `allowedExifFields` is exactly PixelXDimension, PixelYDimension, ColorSpace, ExifVersion, FlashPixVersion and ComponentsConfiguration. `allows(properties:)` requires any present TIFF/Exif dictionary to contain only those fields with `isTechnicalValue` values, and ignores other top-level keys (for example JFIF/PNG metadata that ImageIO may synthesize) rather than rejecting them. `allowsTag(namespace:name:value:)` applies the same allowlists to ImageIO's tag walk only for `http://ns.adobe.com/tiff/1.0/` and `http://ns.adobe.com/exif/1.0/`; every other namespace is rejected. `isTechnicalValue` accepts only finite numbers in 0...1,000,000,000, nonempty numeric strings up to 24 UTF-8 bytes (digits, `.` or `/`), data up to 4 bytes containing digits or bytes ≤4, and arrays of at most 4 numbers in 0...255. `App/Export/ExportDerivativeImage.swift` converts ImageIO's `[CFString: Any]` property keys (including nested TIFF/Exif dictionaries) into the policy's `[String: Any]` shape, keeps the tag walk, and exposes an internal `containsOnlyTechnicalMetadata(properties: [CFString: Any]) -> Bool` overload for `NativeTests`; portable policy tests cover the rules, while native ImageIO dictionary behavior remains unverified without Apple SDK.
