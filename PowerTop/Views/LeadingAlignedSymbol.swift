import AppKit
import SwiftUI

/// SF Symbols carry different internal left bearings (for example `bolt.fill`
/// vs `battery.100`), so leading-aligning the image view still leaves the drawn
/// glyph 1–5 pt apart. This view measures the painted left edge of the symbol
/// and trims that bearing, so the ink starts flush with the icon column edge.
struct LeadingAlignedSymbol: View {
    let name: String
    var size: CGFloat = 12
    var weight: NSFont.Weight = .regular
    var color: Color = .primary

    private static var bearingCache: [String: CGFloat] = [:]
    private static let cacheLock = NSLock()

    private var symbolImage: NSImage {
        let base = NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage()
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        return base.withSymbolConfiguration(config) ?? base
    }

    private var leftBearing: CGFloat {
        let key = "\(name)|\(size)|\(weight.rawValue)"
        Self.cacheLock.lock()
        let cached = Self.bearingCache[key]
        Self.cacheLock.unlock()
        if let cached { return cached }

        let measured = Self.measureLeftBearing(of: symbolImage)
        Self.cacheLock.lock()
        Self.bearingCache[key] = measured
        Self.cacheLock.unlock()
        return measured
    }

    /// Rasterises the symbol at 3x and returns the first painted column in points.
    private static func measureLeftBearing(of image: NSImage) -> CGFloat {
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
        for x in 0..<width {
            for y in 0..<height {
                if data[y * rowBytes + x * 4 + 3] > 24 {
                    return CGFloat(x) / scale
                }
            }
        }
        return 0
    }

    var body: some View {
        Image(nsImage: symbolImage)
            .foregroundStyle(color)
            .offset(x: -leftBearing)
    }
}
