import CoreText
import Foundation
import ScopeReceiptCore
import UIKit

@MainActor
enum ReceiptPDFRenderer {
    static func render(version: ScopeVersion, notes: [ExternalReplyNote], mediaRoot: URL, to destination: URL) throws {
        let input = try ValidatedReceiptExport(version: version, notes: notes, mediaRoot: mediaRoot, exportedAt: Date())
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "ScopeReceipt — local scope record",
            kCGPDFContextCreator as String: "ScopeReceipt"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: PDFLayout.pageBounds, format: format)
        try ProtectedExportFile.publish(to: destination) { staging in
            // UIKit's drawing closure cannot throw. Capture any layout/read error, finish the
            // private PDF context, then throw BEFORE the staging file can be published.
            var drawingError: (any Error)?
            try renderer.writePDF(to: staging) { context in
                do {
                    let layout = PDFLayout(context: context)
                    try draw(input, using: layout)
                } catch {
                    drawingError = error
                }
            }
            if let drawingError { throw drawingError }
        }
    }

    static func aspectFitRect(imageSize: CGSize, in bounds: CGRect) throws -> CGRect {
        guard imageSize.width.isFinite, imageSize.height.isFinite,
              imageSize.width > 0, imageSize.height > 0,
              bounds.width.isFinite, bounds.height.isFinite, bounds.width > 0, bounds.height > 0 else {
            throw ReceiptExportError.layoutCannotProgress
        }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let size = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        return CGRect(x: bounds.midX - size.width / 2, y: bounds.minY, width: size.width, height: size.height)
    }

    private static func draw(_ input: ValidatedReceiptExport, using layout: PDFLayout) throws {
        let receipt = input.receipt
        let version = receipt.version
        let content = version.content
        try layout.beginPage()
        try layout.heading("Scope request — local record", size: 20)
        try layout.paragraph("Job reference: \(content.reference)")
        if !content.customerName.isEmpty { try layout.paragraph("Customer display name: \(content.customerName)") }
        try layout.paragraph("Version \(version.number)")
        try layout.paragraph("Version ID: \(version.id.uuidString)", size: 9)
        try layout.paragraph("Job ID: \(version.jobID.uuidString)", size: 9)
        try layout.paragraph("Version created (device-reported): \(timestamp(version.createdAt))", size: 10)
        try layout.paragraph("Exported (device-reported): \(timestamp(receipt.exportedAt))", size: 10)
        try layout.paragraph(receipt.timestampBasis, size: 10)
        try layout.paragraph(receipt.decisionProvenance, size: 10)

        try layout.heading("Original scope")
        try layout.paragraph(content.baseline)
        try layout.paragraph("Original quoted total: \(version.originalQuote.formatted)")
        try layout.heading("Unexpected arrival condition")
        try layout.paragraph(content.unexpectedCondition)

        try layout.heading("Choice A — additional work")
        try layout.paragraph(content.extraWork)
        try layout.paragraph("Additional quoted charge: \(version.extraCharge.formatted)")
        try layout.paragraph("Revised quoted total: \(version.revisedQuote.formatted)")
        try layout.paragraph("Estimated additional time: \(content.extraMinutes) minutes")
        try layout.heading("Choice B — keep original scope")
        try layout.paragraph("Original quoted total: \(version.originalQuote.formatted)")
        try layout.paragraph("Exclusions:")
        try layout.paragraph(content.exclusions)
        try layout.paragraph("Another possible reply: Do not proceed / contact first. No choice is selected by this export.")

        try layout.heading("Selected photos")
        if version.photos.isEmpty { try layout.paragraph("No photos selected for this version.") }
        for (index, pair) in zip(version.photos, input.derivativeURLs).enumerated() {
            let (photo, url) = pair
            try layout.heading("Photo \(index + 1) of \(version.photos.count)", size: 13)
            try layout.paragraph("Imported (device-reported): \(timestamp(photo.asset.importedAt))", size: 9)
            try layout.paragraph("Import origin: \(photo.asset.origin.rawValue)", size: 9)
            try autoreleasepool {
                let raster = try ExportDerivativeImage.load(at: url, assetID: photo.id)
                try layout.photo(UIImage(cgImage: raster))
            }
            try layout.paragraph("Caption: " + (photo.caption.isEmpty ? "No caption recorded." : photo.caption))
        }

        try layout.heading("Operator-recorded external reply notes")
        try layout.paragraph("Operator-recorded. Not independently verified.")
        if receipt.outsideReplyNotes.isEmpty {
            try layout.paragraph("No operator-recorded external reply notes for this version.")
        }
        for (index, note) in receipt.outsideReplyNotes.enumerated() {
            try layout.heading("Operator entry \(index + 1)", size: 12)
            try layout.paragraph(note.provenance)
            try layout.paragraph("Recorded (device-reported): \(timestamp(note.recordedAt))", size: 10)
            try layout.paragraph("Reported choice (operator entry): \(note.choice.title)")
            try layout.paragraph("Reported channel: \(note.channel.title)")
            try layout.paragraph(note.note)
        }

        try layout.heading("Limitations")
        try layout.paragraph("Local scope and quote record, not an invoice. Export/share completion does not establish delivery, reading or agreement.")
        try layout.paragraph("Only the selected metadata-stripped share derivatives are included. Imported source images are not certified originals; device import times are not capture-time proof.")
        try layout.paragraph(receipt.limitations)
        try layout.paragraph(ExportCoordinator.retentionNotice)
    }

    private static func timestamp(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }
}

/// Incremental CoreText line layout. All input UTF-16 is consumed exactly once, including
/// hard line breaks. There is no unbounded "retry on a fresh page" loop or clipped text box.
@MainActor
private final class PDFLayout {
    static let pageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
    private static let body = CGRect(x: 42, y: 64, width: 528, height: 672)
    private let context: UIGraphicsPDFRendererContext
    private var y = PDFLayout.body.minY
    private var page = 0

    init(context: UIGraphicsPDFRendererContext) { self.context = context }

    func beginPage() throws {
        guard page < 256 else { throw ReceiptExportError.pageLimit }
        context.beginPage()
        page += 1
        y = Self.body.minY
        let small: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.black
        ]
        ("ScopeReceipt | Local scope record" as NSString).draw(
            in: CGRect(x: 42, y: 28, width: 528, height: 18), withAttributes: small
        )
        ("Page \(page) | Device-reported times | Operator-recorded notes" as NSString).draw(
            in: CGRect(x: 42, y: 758, width: 528, height: 18), withAttributes: small
        )
    }

    func heading(_ text: String, size: CGFloat = 15) throws {
        try ensureSpace(size * 2 + 12)
        if y > Self.body.minY { y += 8 }
        try paragraph(text, font: UIFont.systemFont(ofSize: size, weight: .semibold))
    }

    func paragraph(_ text: String, size: CGFloat = 11) throws {
        try paragraph(text, font: UIFont.systemFont(ofSize: size))
    }

    func photo(_ image: UIImage) throws {
        let box = CGRect(x: Self.body.minX, y: 0, width: Self.body.width, height: 320)
        let fitted = try ReceiptPDFRenderer.aspectFitRect(imageSize: image.size, in: box)
        try ensureSpace(fitted.height + 8)
        let target = CGRect(x: fitted.minX, y: y, width: fitted.width, height: fitted.height)
        image.draw(in: target)
        y += target.height + 8
    }

    private func paragraph(_ text: String, font: UIFont) throws {
        guard !text.isEmpty else { return }
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineBreakMode = .byWordWrapping
        let attributed = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: UIColor.black, .paragraphStyle: paragraphStyle
        ])
        let typesetter = CTTypesetterCreateWithAttributedString(attributed as CFAttributedString)
        let utf16 = text as NSString
        var offset = 0
        while offset < utf16.length {
            // Word breaks first; explicit cluster fallback for unbroken tokens/oversized glyphs.
            let wordBreak = CTTypesetterSuggestLineBreak(typesetter, offset, Double(Self.body.width))
            let suggested = wordBreak > 0 ? wordBreak : CTTypesetterSuggestClusterBreak(typesetter, offset, Double(Self.body.width))
            var count = safeLength(suggested, in: utf16, from: offset)
            var line = CTTypesetterCreateLine(typesetter, CFRange(location: offset, length: count))
            if CTLineGetTypographicBounds(line, nil, nil, nil) > Double(Self.body.width) {
                count = safeLength(
                    CTTypesetterSuggestClusterBreak(typesetter, offset, Double(Self.body.width)), in: utf16, from: offset
                )
                line = CTTypesetterCreateLine(typesetter, CFRange(location: offset, length: count))
            }
            guard count > 0, count <= utf16.length - offset else {
                throw ReceiptExportError.layoutCannotProgress
            }
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            var leading: CGFloat = 0
            let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
            guard width.isFinite, ascent.isFinite, descent.isFinite, leading.isFinite else {
                throw ReceiptExportError.layoutCannotProgress
            }
            // A single composed character can be wider than a page. Uniformly scale that
            // line rather than split a surrogate/ZWJ sequence, clip it, or retry forever.
            let scale = min(1, Self.body.width / max(CGFloat(width), 1))
            let height = max(font.lineHeight, ascent + descent + max(leading, 0)) * scale + 2
            guard scale.isFinite, scale > 0, height.isFinite, height > 0 else {
                throw ReceiptExportError.layoutCannotProgress
            }
            try ensureSpace(height)
            let graphics = context.cgContext
            graphics.saveGState()
            graphics.textMatrix = .identity
            graphics.translateBy(x: Self.body.minX, y: y + ascent * scale)
            graphics.scaleBy(x: scale, y: -scale)
            graphics.textPosition = .zero
            CTLineDraw(line, graphics)
            graphics.restoreGState()
            y += height
            offset += count // Strict progress invariant: every iteration consumes >=1 UTF-16 unit.
        }
        y += 5
    }

    private func safeLength(_ proposed: Int, in text: NSString, from offset: Int) -> Int {
        var count = min(max(proposed, 0), text.length - offset)
        if count > 0 {
            let finalCluster = text.rangeOfComposedCharacterSequence(at: offset + count - 1)
            if NSMaxRange(finalCluster) != offset + count {
                count = max(0, finalCluster.location - offset)
            }
        }
        if count == 0 {
            count = NSMaxRange(text.rangeOfComposedCharacterSequence(at: offset)) - offset
        }
        return count
    }

    private func ensureSpace(_ height: CGFloat) throws {
        guard height.isFinite, height > 0, height <= Self.body.height else {
            throw ReceiptExportError.layoutCannotProgress
        }
        if y + height > Self.body.maxY { try beginPage() }
    }
}
