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

    var body: some View {
        HStack(alignment: .top, spacing: PowerLayout.iconSpacing) {
            LeadingAlignedSymbol(name: icon, color: iconColor)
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
                }
            } else {
                Text(label)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)

                Text(value)
                    .fontWeight(.medium)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
        }
        .font(.system(size: 12))
    }
}
