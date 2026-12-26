import SwiftUI

/// Deterministic capsule progress bar shared by the popover battery rows and
/// the detail window's overview rows.
///
/// The bar is drawn directly from a clamped `value / total` fraction with
/// SwiftUI shapes. It deliberately does not wrap `ProgressView`: on macOS a
/// linear `ProgressView` is hosted by `NSProgressIndicator`, which brings its
/// own control animation/appearance handling into the popover. Without that
/// control there is nothing to replay when the popover appears, when the
/// appearance changes (dark, light, Increase Contrast) or when a 1-second
/// sample updates the value.
struct MetricBar: View {
    let value: Double
    var total: Double = 100
    let tint: Color
    /// Visible thickness of the capsule; callers reserve the row height.
    var thickness: CGFloat = 6

    /// Clamped 0...1 fraction. Non-finite or non-positive inputs draw empty.
    private var fraction: CGFloat {
        guard value.isFinite, total.isFinite, total > 0 else { return 0 }
        return CGFloat(min(max(value / total, 0), 1))
    }

    var body: some View {
        Capsule(style: .continuous)
            .fill(Color(nsColor: .quaternaryLabelColor))
            .frame(maxWidth: .infinity)
            .frame(height: thickness)
            .overlay {
                GeometryReader { proxy in
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: proxy.size.width * fraction, height: thickness)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .clipShape(Capsule(style: .continuous))
            .accessibilityHidden(true)
    }
}
