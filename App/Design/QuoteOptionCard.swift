import SwiftUI
import ScopeReceiptCore

/// A neutral, non-selecting comparison card. The visual treatment never implies
/// that either quote is selected, approved, sent, or preferred.
struct QuoteOptionCard: View {
    let letter: String
    let title: String
    let description: String
    let detail: String
    let totalLabel: String
    let total: Money

    var body: some View {
        VStack(alignment: .leading, spacing: ReceiptDesign.contentSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Choice \(letter)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ReceiptDesign.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(ReceiptDesign.accent.opacity(0.10), in: Capsule())
                Spacer(minLength: 0)
                Text("Not selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(description)
                    .font(.body)
                    .lineSpacing(ReceiptTypography.bodyLeading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            QuotedAmount(label: totalLabel, amount: total)
        }
        .receiptCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Choice \(letter), \(title). \(description) \(detail). \(totalLabel): \(total.formatted). Not selected.")
    }
}
