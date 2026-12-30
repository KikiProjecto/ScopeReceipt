import Foundation
import Testing
@testable import ScopeReceiptCore

struct DerivativeImageMetadataPolicyTests {
    private func number(_ value: Int) -> NSNumber { NSNumber(value: value) }

    @Test func acceptsBenignSynthesizedTopLevelKeys() {
        #expect(DerivativeImageMetadataPolicy.allows(properties: [:]))
        #expect(DerivativeImageMetadataPolicy.allows(properties: [
            "JFIF": ["DensityUnit": number(1), "XDensity": number(72)],
            "PNG": ["InterlaceType": number(0)],
            "PixelWidth": number(1200),
            "PixelHeight": number(900),
            "Orientation": number(1),
            "Format": "JPEG"
        ]))
    }

    @Test func acceptsAllowedTechnicalTIFFAndExifFields() {
        #expect(DerivativeImageMetadataPolicy.allows(properties: [
            "TIFF": [
                "Orientation": number(1), "XResolution": number(72),
                "YResolution": number(72), "ResolutionUnit": number(2)
            ],
            "Exif": [
                "PixelXDimension": number(1200), "PixelYDimension": number(900),
                "ColorSpace": number(1), "ExifVersion": Data([48, 50, 51, 50]),
                "FlashPixVersion": "0100", "ComponentsConfiguration": Data([1, 2, 3, 0])
            ]
        ]))
        #expect(DerivativeImageMetadataPolicy.allowedTIFFFields == [
            "Orientation", "XResolution", "YResolution", "ResolutionUnit"
        ])
        #expect(DerivativeImageMetadataPolicy.allowedExifFields == [
            "PixelXDimension", "PixelYDimension", "ColorSpace", "ExifVersion",
            "FlashPixVersion", "ComponentsConfiguration"
        ])
    }

    @Test func rejectsEveryPrivateDictionaryKeyName() {
        let expected: Set<String> = [
            "8BIM", "CIFF", "DNG", "ExifAux", "GPS", "IPTC",
            "MakerApple", "MakerCanon", "MakerNikon", "MakerMinolta",
            "MakerFuji", "MakerOlympus", "MakerPentax"
        ]
        #expect(DerivativeImageMetadataPolicy.rejectedKeyNames == expected)
        for key in expected {
            #expect(!DerivativeImageMetadataPolicy.allows(properties: [key: ["Anything": number(1)]]), "\(key)")
            #expect(!DerivativeImageMetadataPolicy.allows(properties: [key: "secret"]), "\(key)")
        }
    }

    @Test(arguments: ["Make", "Model", "Software", "DateTime", "ImageDescription", "Artist", "HostComputer", "TileWidth"])
    func rejectsUnlistedTIFFField(_ field: String) {
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "TIFF": [field: number(1)]
        ]))
    }

    @Test(arguments: ["DateTimeOriginal", "DateTimeDigitized", "LensModel", "UserComment", "FNumber", "ExposureTime", "SubsecTime", "BodySerialNumber"])
    func rejectsUnlistedExifField(_ field: String) {
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "Exif": [field: number(1)]
        ]))
    }

    @Test func rejectsNonDictionaryOrNonTechnicalNestedContent() {
        #expect(!DerivativeImageMetadataPolicy.allows(properties: ["TIFF": "not a dictionary"]))
        #expect(!DerivativeImageMetadataPolicy.allows(properties: ["Exif": NSNull()]))
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "TIFF": ["Orientation": number(1), "Software": number(1)]
        ]))
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "TIFF": ["XResolution": "seventy-two"]
        ]))
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "Exif": ["UserComment": "free-form text"]
        ]))
        #expect(!DerivativeImageMetadataPolicy.allows(properties: [
            "Exif": ["ColorSpace": number(-1)]
        ]))
    }

    @Test func technicalValueBounds() {
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(number(0)))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(number(1_000_000_000)))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(NSNumber(value: 72.5)))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(number(-1)))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(number(1_000_000_001)))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(NSNumber(value: Double.nan)))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(NSNumber(value: Double.infinity)))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(NSNumber(value: -Double.infinity)))

        #expect(DerivativeImageMetadataPolicy.isTechnicalValue("0100"))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue("72/1"))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue("12.5"))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(""))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue("not numeric"))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue("2024:01:01 12:00:00"))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(String(repeating: "1", count: 25)))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(String(repeating: "1", count: 24)))

        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(Data([48, 50, 51, 50])))
        #expect(DerivativeImageMetadataPolicy.isTechnicalValue(Data([1, 2, 3, 0])))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(Data([5])))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(Data(repeating: 49, count: 5)))

        #expect(DerivativeImageMetadataPolicy.isTechnicalValue([number(1), number(255)]))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue([number(1), number(256)]))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue([number(1), number(2), number(3), number(4), number(5)]))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(["text"]))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(NSNull()))
        #expect(!DerivativeImageMetadataPolicy.isTechnicalValue(["nested": number(1)]))
    }

    @Test func tagWalkRequiresAllowedNamespaceNameAndValue() {
        let tiff = DerivativeImageMetadataPolicy.tiffNamespace
        let exif = DerivativeImageMetadataPolicy.exifNamespace
        #expect(DerivativeImageMetadataPolicy.allowsTag(namespace: tiff, name: "Orientation", value: number(6)))
        #expect(DerivativeImageMetadataPolicy.allowsTag(namespace: exif, name: "PixelXDimension", value: number(1200)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: tiff, name: "Make", value: "Acme"))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: exif, name: "UserComment", value: "note"))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: tiff, name: "Orientation", value: "sideways"))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: tiff, name: "Make", value: number(1)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: "http://ns.adobe.com/xmp/1.0/", name: "Orientation", value: number(1)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: "http://ns.adobe.com/tiff/1.0", name: "Orientation", value: number(1)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: "https://ns.adobe.com/tiff/1.0/", name: "Orientation", value: number(1)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: "http://ns.adobe.com/exif/1.0/", name: "Orientation", value: number(1)))
        #expect(!DerivativeImageMetadataPolicy.allowsTag(namespace: "http://ns.adobe.com/tiff/1.0/", name: "PixelXDimension", value: number(1200)))
    }
}
