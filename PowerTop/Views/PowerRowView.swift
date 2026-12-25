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
    /// Emphasised power figure: primary label, larger bold rounded value.
    /// The popover pairs this with a tinted capsule behind the row.
    var emphasized: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: PowerLayout.iconSpacing) {
            CenterAlignedSymbol(name: icon, color: iconColor)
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
                        .foregroundStyle(emphasized ? .primary : .secondary)
                        .fontWeight(emphasized ? .medium : .regular)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .fixedSize(horizontal: false, vertical: true)
                    if let note, !note.isEmpty {
                        Text(note)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                            .minimumScaleFactor(0.9)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(value)
                    .font(emphasized
                        ? .system(size: 13, weight: .semibold, design: .rounded)
                        : .system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
        }
        .font(.system(size: 12))
    }
}
