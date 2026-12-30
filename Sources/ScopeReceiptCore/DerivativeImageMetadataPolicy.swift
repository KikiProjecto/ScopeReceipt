import Foundation

/// Allowlist for metadata on app-generated share JPEGs. The exporter re-encodes pixels only;
/// this policy rejects private dictionaries, unknown TIFF/Exif fields and non-technical values
/// without depending on ImageIO, so the rules stay portable and unit-testable.
public enum DerivativeImageMetadataPolicy {
    /// Top-level dictionaries that may carry private, location, caption or maker data.
    public static let rejectedKeyNames: Set<String> = [
        "8BIM", "CIFF", "DNG", "ExifAux", "GPS", "IPTC",
        "MakerApple", "MakerCanon", "MakerNikon", "MakerMinolta",
        "MakerFuji", "MakerOlympus", "MakerPentax"
    ]

    /// The only TIFF fields ImageIO may synthesize for an orientation-normalized derivative.
    public static let allowedTIFFFields: Set<String> = [
        "Orientation", "XResolution", "YResolution", "ResolutionUnit"
    ]

    /// The only Exif fields ImageIO may synthesize for a re-encoded derivative.
    public static let allowedExifFields: Set<String> = [
        "PixelXDimension", "PixelYDimension", "ColorSpace", "ExifVersion",
        "FlashPixVersion", "ComponentsConfiguration"
    ]

    public static let tiffNamespace = "http://ns.adobe.com/tiff/1.0/"
    public static let exifNamespace = "http://ns.adobe.com/exif/1.0/"

    /// Validates ImageIO's property dictionary shape. Only TIFF/Exif dictionaries are inspected;
    /// other top-level keys (for example JFIF or PNG entries ImageIO synthesizes) are ignored.
    public static func allows(properties: [String: Any]) -> Bool {
        for name in rejectedKeyNames where properties[name] != nil {
            return false
        }
        if let raw = properties["TIFF"] {
            guard let fields = raw as? [String: Any],
                  fields.allSatisfy({ allowedTIFFFields.contains($0.key) && isTechnicalValue($0.value) }) else {
                return false
            }
        }
        if let raw = properties["Exif"] {
            guard let fields = raw as? [String: Any],
                  fields.allSatisfy({ allowedExifFields.contains($0.key) && isTechnicalValue($0.value) }) else {
                return false
            }
        }
        return true
    }

    /// Validates one tag from ImageIO's metadata walk. Namespaces outside TIFF 1.0 and Exif 1.0
    /// are always refused, even when the tag name matches an allowed field.
    public static func allowsTag(namespace: String, name: String, value: Any) -> Bool {
        let allowed: Set<String>
        switch namespace {
        case tiffNamespace: allowed = allowedTIFFFields
        case exifNamespace: allowed = allowedExifFields
        default: return false
        }
        return allowed.contains(name) && isTechnicalValue(value)
    }

    /// ImageIO synthesizes numeric orientation, resolution, color and version tags. Permit
    /// only small numeric values/arrays, never free-form strings, nested bags or private XMP.
    public static func isTechnicalValue(_ value: Any) -> Bool {
        if let number = value as? NSNumber {
            return number.doubleValue.isFinite && (0...1_000_000_000).contains(number.doubleValue)
        }
        if let string = value as? String {
            return !string.isEmpty && string.utf8.count <= 24 && string.utf8.allSatisfy {
                (48...57).contains($0) || $0 == 46 || $0 == 47
            }
        }
        if let bytes = value as? Data {
            return bytes.count <= 4 && bytes.allSatisfy { (48...57).contains($0) || $0 <= 4 }
        }
        if let numbers = value as? [NSNumber] {
            return numbers.count <= 4 && numbers.allSatisfy { (0...255).contains($0.intValue) }
        }
        return false
    }
}
