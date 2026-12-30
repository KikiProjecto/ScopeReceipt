import SwiftUI
import ScopeReceiptCore

/// One restrained design system for ScopeReceipt: precision utility with native
/// materials, clear type roles and Apple-style fluid, interruptible feedback.
enum ReceiptDesign {
    static let accent = Color("AccentColor")
    /// High-contrast text/icon tints for warnings and errors (light and dark assets).
    static let warning = Color("WarningColor")
    static let danger = Color("DangerColor")
    static let controlHeight: CGFloat = 44
    static let minimumTouch: CGFloat = 44
    static let cardRadius: CGFloat = 16
    static let insetRadius: CGFloat = 12
    static let cardPadding: CGFloat = 16
    static let contentSpacing: CGFloat = 12
    static let sectionSpacing: CGFloat = 16
    static let amountSurface = Color(.tertiarySystemGroupedBackground)
    static let cardSurface = Color(.secondarySystemGroupedBackground)
    static let hairline = Color.primary.opacity(0.08)
    static let pressedOpacity: Double = 0.82
    static let disabledOpacity: Double = 0.48
}

/// Springs follow Apple's fluid-interface model. Start critically damped (no bounce).
/// Keep a slight bounce only for momentum-driven beats. Reduced motion uses a short fade.
enum ReceiptMotion {
    static let standard = Animation.spring(response: 0.4, dampingFraction: 1.0)
    static let quick = Animation.spring(response: 0.3, dampingFraction: 1.0)
    static let momentum = Animation.spring(response: 0.35, dampingFraction: 0.8)

    static func resolve(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .linear(duration: 0.08) : animation
    }
}

/// Size-specific tracking and leading: tighter as display text grows, near zero for body.
enum ReceiptTypography {
    static let displayTracking: CGFloat = -0.5
    static let titleTracking: CGFloat = -0.3
    static let bodyLeading: CGFloat = 2
}

/// Card surface used for comparison choices, amounts and notices.
struct ReceiptCardStyle: ViewModifier {
    var padding: CGFloat = ReceiptDesign.cardPadding
    var emphasized: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: ReceiptDesign.cardRadius, style: .continuous)
                    .fill(ReceiptDesign.cardSurface)
            )
            .overlay {
                RoundedRectangle(cornerRadius: ReceiptDesign.cardRadius, style: .continuous)
                    .strokeBorder(emphasized ? ReceiptDesign.accent.opacity(0.38) : ReceiptDesign.hairline, lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

/// Translucent bottom action bar. Content scrolls beneath it.
/// Reduce Transparency swaps the material for a solid surface with a hairline edge.
struct ReceiptBottomBarStyle: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background {
                if reduceTransparency {
                    Rectangle().fill(Color(.systemBackground)).ignoresSafeArea(edges: .bottom)
                } else {
                    Rectangle().fill(.ultraThinMaterial).ignoresSafeArea(edges: .bottom)
                }
            }
            .overlay(alignment: .top) {
                Rectangle().fill(ReceiptDesign.hairline).frame(height: 1).accessibilityHidden(true)
            }
    }
}

extension View {
    func receiptCard(padding: CGFloat = ReceiptDesign.cardPadding, emphasized: Bool = false) -> some View {
        modifier(ReceiptCardStyle(padding: padding, emphasized: emphasized))
    }

    func receiptBottomBar() -> some View {
        modifier(ReceiptBottomBarStyle())
    }
}

/// Brand mark: a folded receipt with two quoted choices. Matches the app icon.
struct ReceiptBrandMark: View {
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(ReceiptDesign.accent)
            Image("BrandMarkGlyph")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color("OnAccentColor"))
                .frame(width: size * 0.9, height: size * 0.9)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct Notice: View {
    let title: String
    let detail: String
    var symbol = "info.circle"
    var tint: Color = ReceiptDesign.accent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(ReceiptTypography.bodyLeading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ReceiptDesign.cardPadding)
        .background(ReceiptDesign.cardSurface, in: RoundedRectangle(cornerRadius: ReceiptDesign.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ReceiptDesign.cardRadius, style: .continuous)
                .strokeBorder(ReceiptDesign.hairline, lineWidth: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct QuotedAmount: View {
    let label: String
    let amount: Money
    var emphasized = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(amount.formatted)
                .font(emphasized ? .title2.weight(.semibold) : .headline)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(ReceiptDesign.amountSurface, in: RoundedRectangle(cornerRadius: ReceiptDesign.insetRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Persistent visible labels survive filled fields, editing and large text settings.
/// Native text styles and controls remain responsible for Dynamic Type and input behavior.
struct ReceiptInput: View {
    let title: String
    let prompt: String
    @Binding var text: String
    var lines: ClosedRange<Int> = 1...1
    var limit: Int? = nil
    let identifier: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true) // The input repeats this exact label for VoiceOver.
            Group {
                if lines.upperBound == 1 {
                    TextField(prompt, text: $text)
                } else {
                    TextField(prompt, text: $text, axis: .vertical).lineLimit(lines)
                }
            }
                .font(.body)
                .frame(minHeight: ReceiptDesign.controlHeight)
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
            if let limit {
                Text(text.count > limit
                     ? "\(text.count) / \(limit) characters. Remove \(text.count - limit) to save."
                     : "\(text.count) / \(limit) characters")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(text.count > limit ? ReceiptDesign.danger : Color.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Uses the standard Button interaction while keeping foreground contrast explicit in
/// both asset modes. No custom gesture or motion competes with native navigation.
struct ReceiptPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 48)
            .foregroundStyle(Color("OnAccentColor"))
            .background(ReceiptDesign.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.48)
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.985 : 1)
            .animation(reduceMotion ? .linear(duration: 0.08) : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Secondary action: same touch height and press response, quieter surface.
struct ReceiptSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .foregroundStyle(ReceiptDesign.accent)
            .background(ReceiptDesign.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(ReceiptDesign.accent.opacity(0.22), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.4)
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.985 : 1)
            .animation(reduceMotion ? .linear(duration: 0.08) : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct ErrorMessage: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    init(_ error: any Error, title: String = "Could not finish") { self.title = title; detail = error.localizedDescription }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let urls: [URL]
}

extension Date {
    var deviceDisplay: String { formatted(date: .abbreviated, time: .shortened) + " " + (TimeZone.current.abbreviation() ?? TimeZone.current.identifier) }
}
