import AppKit
import SwiftUI

/// Renders a tag's custom logo image if available, or a colored initial badge otherwise.
struct TagLogoView: View {
    let tag: TagItem?
    let fallbackName: String
    var size: CGFloat = 16

    private var initial: String {
        let name = (tag?.name ?? fallbackName).trimmingCharacters(in: .whitespacesAndNewlines)
        return String(name.prefix(1)).uppercased()
    }

    var body: some View {
        Group {
            if let data = tag?.imageData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    (tag?.color ?? Color.cyan)
                    Text(initial.isEmpty ? "#" : initial)
                        .font(.system(size: size * 0.56, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }

    /// Generates a 16x16 NSImage for native macOS Menu items so dropdowns show tag logos.
    @MainActor
    static func menuIcon(for tag: TagItem) -> NSImage {
        if let data = tag.imageData, let img = NSImage(data: data) {
            img.size = NSSize(width: 16, height: 16)
            return img
        }

        let size = NSSize(width: 16, height: 16)
        let image = NSImage(size: size)
        image.lockFocus()
        let rect = NSRect(origin: .zero, size: size)
        let path = NSBezierPath(roundedRect: rect, xRadius: 4.5, yRadius: 4.5)
        NSColor(tag.color).setFill()
        path.fill()

        let initial = String(tag.name.prefix(1)).uppercased()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 9.5, weight: .bold),
            .foregroundColor: NSColor.white
        ]
        let textSize = initial.size(withAttributes: attrs)
        let textOrigin = NSPoint(
            x: (size.width - textSize.width) / 2,
            y: (size.height - textSize.height) / 2
        )
        initial.draw(at: textOrigin, withAttributes: attrs)
        image.unlockFocus()
        return image
    }
}

