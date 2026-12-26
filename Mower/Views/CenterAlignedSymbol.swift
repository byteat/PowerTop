import AppKit
import SwiftUI

/// SF Symbols have asymmetric internal left/right bearings, so centring the
/// image view in a fixed column still leaves the drawn glyph's centre off by up
/// to 5 pt. This view measures the painted horizontal centre of each symbol
/// and offsets it onto the exact centre of the icon column.
struct CenterAlignedSymbol: View {
    let name: String
    var size: CGFloat = 12
    var weight: NSFont.Weight = .regular
    var color: Color = .primary
    var columnWidth: CGFloat = PowerLayout.iconColumn

    private static var centerCache: [String: CGFloat] = [:]
    private static let cacheLock = NSLock()

    private var symbolImage: NSImage {
        let base = NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage()
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        return base.withSymbolConfiguration(config) ?? base
    }

    private var inkCenter: CGFloat {
        let key = "\(name)|\(size)|\(weight.rawValue)"
        Self.cacheLock.lock()
        let cached = Self.centerCache[key]
        Self.cacheLock.unlock()
        if let cached { return cached }

        let measured = Self.measureInkCenter(of: symbolImage)
        Self.cacheLock.lock()
        Self.centerCache[key] = measured
        Self.cacheLock.unlock()
        return measured
    }

    /// Rasterises the symbol at 3x and returns the painted horizontal midpoint in points.
    private static func measureInkCenter(of image: NSImage) -> CGFloat {
        let scale: CGFloat = 3
        let width = max(1, Int(ceil(image.size.width * scale)))
        let height = max(1, Int(ceil(image.size.height * scale)))
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return 0 }

        rep.size = image.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: image.size))
        NSGraphicsContext.restoreGraphicsState()

        guard let data = rep.bitmapData else { return 0 }
        let rowBytes = rep.bytesPerRow
        var minX = width
        var maxX = -1
        for y in 0..<height {
            for x in 0..<width {
                if data[y * rowBytes + x * 4 + 3] > 24 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                }
            }
        }
        guard maxX >= minX else { return image.size.width / 2 }
        return CGFloat(minX + maxX) / (2 * scale)
    }

    var body: some View {
        Image(nsImage: symbolImage)
            .foregroundStyle(color)
            .offset(x: columnWidth / 2 - inkCenter)
    }
}
