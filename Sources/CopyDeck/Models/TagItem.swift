import AppKit
import Foundation
import SwiftUI

/// Represents a user-defined tag with an optional custom logo image or fallback accent color.
public struct TagItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var colorHex: String
    public var imageData: Data?

    public init(
        id: UUID = UUID(),
        name: String,
        colorHex: String = "#38BDF8",
        imageData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.imageData = imageData
    }

    public var color: Color {
        Color(hex: colorHex) ?? Color(red: 0.22, green: 0.74, blue: 0.97)
    }

    public static let presetColors: [String] = [
        "#38BDF8", // Sky Cyan
        "#6366F1", // Indigo
        "#10B981", // Emerald
        "#F59E0B", // Amber
        "#EF4444", // Coral Red
        "#EC4899", // Pink
        "#8B5CF6", // Violet
        "#14B8A6"  // Teal
    ]

    /// Resizes a user-selected image to a lightweight 64x64 PNG thumbnail.
    @MainActor
    public static func makeThumbnailData(from url: URL) -> Data? {
        guard let image = NSImage(contentsOf: url) else { return nil }
        let targetSize = NSSize(width: 64, height: 64)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 64,
            pixelsHigh: 64,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep, let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        image.draw(in: NSRect(origin: .zero, size: targetSize), from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        return rep.representation(using: .png, properties: [:])
    }
}

public extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    func toHex() -> String {
        let nsColor = NSColor(self).usingColorSpace(.sRGB) ?? NSColor.systemBlue
        let r = Int(round(nsColor.redComponent * 255))
        let g = Int(round(nsColor.greenComponent * 255))
        let b = Int(round(nsColor.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

