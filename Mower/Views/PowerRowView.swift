import SwiftUI

/// Shared horizontal geometry for titles, icons and text across all panels.
/// Alignment is measured from each panel's leading content edge: icons start at
/// 0, and label text starts at `iconColumn + iconSpacing` (leading-aligned).
enum PowerLayout {
    static let popoverInset: CGFloat = 14
    static let iconColumn: CGFloat = 18
    static let iconSpacing: CGFloat = 8
    static let capsuleInset: CGFloat = 12
    static let sectionIconColumn: CGFloat = 14
    static let sectionIconSpacing: CGFloat = 6
    static var sectionTextIndent: CGFloat { sectionIconColumn + sectionIconSpacing }
}

/// Dedicated accent for each of the four highlighted power rows.
///
/// Built from system semantic colours (blue / green / indigo / purple) with a
/// dynamic provider so the ink and the capsule fill adapt to light, dark and
/// Increase Contrast appearances. In light appearance the colour is deepened
/// toward black and in dark appearance lifted toward white, which keeps text
/// contrast on the tinted capsule well above WCAG AA while staying recognisably
/// the same hue family as the row icon.
struct PowerAccent {
    /// Dynamic NSColor behind `tint` / `fill` (kept for contrast verification).
    let ink: NSColor
    let capsule: NSColor
    let tint: Color
    let fill: Color

    init(_ base: NSColor) {
        let ink = NSColor(name: nil) { appearance in
            let rgb = base.usingColorSpace(.sRGB) ?? base
            let look = PowerAccent.look(for: appearance)
            let amount = look.highContrast ? (look.dark ? 0.50 : 0.50) : (look.dark ? 0.34 : 0.40)
            return look.dark
                ? NSColor(srgbRed: rgb.redComponent + (1 - rgb.redComponent) * amount,
                          green: rgb.greenComponent + (1 - rgb.greenComponent) * amount,
                          blue: rgb.blueComponent + (1 - rgb.blueComponent) * amount,
                          alpha: 1)
                : NSColor(srgbRed: rgb.redComponent * (1 - amount),
                          green: rgb.greenComponent * (1 - amount),
                          blue: rgb.blueComponent * (1 - amount),
                          alpha: 1)
        }
        let capsule = NSColor(name: nil) { appearance in
            let look = PowerAccent.look(for: appearance)
            let alpha: CGFloat = look.dark ? (look.highContrast ? 0.34 : 0.24) : (look.highContrast ? 0.20 : 0.14)
            return base.withAlphaComponent(alpha)
        }
        self.ink = ink
        self.capsule = capsule
        self.tint = Color(nsColor: ink)
        self.fill = Color(nsColor: capsule)
    }

    private static func look(for appearance: NSAppearance) -> (dark: Bool, highContrast: Bool) {
        // macOS normalises the high-contrast appearance names to aqua/darkAqua,
        // so read the system Increase Contrast switch as well.
        let systemHighContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        let direct = appearance.name
        if direct == .accessibilityHighContrastAqua { return (false, true) }
        if direct == .accessibilityHighContrastDarkAqua { return (true, true) }
        if direct == .darkAqua { return (true, systemHighContrast) }
        if direct == .aqua { return (false, systemHighContrast) }
        // Nested / unnamed appearances: resolve the effective match.
        let match = appearance.bestMatch(from: [
            .accessibilityHighContrastAqua,
            .accessibilityHighContrastDarkAqua,
            .aqua,
            .darkAqua,
        ])
        let dark = match == .darkAqua || match == .accessibilityHighContrastDarkAqua
        let highContrast = systemHighContrast || match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua
        return (dark, highContrast)
    }

    /// Whole-Machine Load — blue.
    static let system = PowerAccent(.systemBlue)
    /// Hardware Power — green.
    static let hardware = PowerAccent(.systemGreen)
    /// Software Power — indigo.
    static let software = PowerAccent(.systemIndigo)
    /// Difference Power — purple.
    static let difference = PowerAccent(.systemPurple)
    /// Outside the Package & Other — teal, distinct from blue / green / indigo / purple.
    static let outside = PowerAccent(.systemTeal)
}

struct PowerRowView: View {
    /// Shared with popover metric bar rows for left-edge alignment.
    static let iconWidth: CGFloat = PowerLayout.iconColumn

    let icon: String
    let iconColor: Color
    let label: String
    let value: String
    var wrapsValue: Bool = false
    /// Short explanation shown under the label in a smaller secondary style.
    /// Wraps up to two lines on the 280 pt popover without squeezing the value.
    var note: String? = nil
    /// Emphasised power figure: larger bold rounded value. The popover pairs
    /// this with a tinted capsule behind the row.
    var emphasized: Bool = false
    /// When set on an emphasised row, the icon, label and value all use this
    /// row's own accent colour; other rows keep the neutral primary/secondary
    /// hierarchy.
    var accent: PowerAccent? = nil
    /// Line limit for the note. The popover keeps short notes to 3 lines; the
    /// hover panel passes nil so the fuller hierarchy notes wrap in full.
    var noteLineLimit: Int? = 3

    private var labelColor: Color {
        if let accent { return accent.tint }
        // Neutral rows (including the highlighted popover load row) match the
        // detail view: secondary label, primary value.
        return .secondary
    }

    private var valueColor: Color {
        accent?.tint ?? .primary
    }

    private var labelWeight: Font.Weight {
        guard emphasized else { return .regular }
        return accent == nil ? .medium : .semibold
    }

    private var valueFont: Font {
        guard emphasized else { return .system(size: 12, weight: .medium) }
        return .system(size: 13, weight: accent == nil ? .bold : .semibold, design: .rounded)
    }

    var body: some View {
        HStack(alignment: .top, spacing: PowerLayout.iconSpacing) {
            CenterAlignedSymbol(name: icon, color: accent?.tint ?? iconColor)
                .frame(width: Self.iconWidth, alignment: .leading)
                .padding(.top, 1)

            if wrapsValue {
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                    Text(value)
                        .fontWeight(.medium)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let note, !note.isEmpty {
                        Text(note)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .foregroundStyle(labelColor)
                        .fontWeight(labelWeight)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .fixedSize(horizontal: false, vertical: true)
                    if let note, !note.isEmpty {
                        Text(note)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(noteLineLimit)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(value)
                    .font(valueFont)
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
        }
        .font(.system(size: 12))
    }
}
