#!/usr/bin/env swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Generates a crisp macOS AppIcon.iconset and converts it to Resources/AppIcon.icns.
let fileManager = FileManager.default
let outputIcnsPath = CommandLine.arguments.dropFirst().first ?? "Resources/AppIcon.icns"
let outputParent = URL(fileURLWithPath: outputIcnsPath).deletingLastPathComponent()
try fileManager.createDirectory(at: outputParent, withIntermediateDirectories: true)
let iconsetURL = outputParent.appendingPathComponent("AppIcon.iconset", isDirectory: true)
try? fileManager.removeItem(at: iconsetURL)

try fileManager.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func addRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(path)
}

func renderPNG(size: Int, to url: URL) throws {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw NSError(domain: "IconGen", code: 1)
    }

    let rect = CGRect(x: 0, y: 0, width: s, height: s)
    let cardRect = rect.insetBy(dx: s * 0.08, dy: s * 0.08)
    let corner = s * 0.22

    // Clip to rounded icon shape and draw dark-teal gradient
    ctx.saveGState()
    addRoundedRect(ctx, rect: cardRect, radius: corner)
    ctx.clip()

    let colors = [
        CGColor(red: 0.04, green: 0.31, blue: 0.40, alpha: 1.0),
        CGColor(red: 0.03, green: 0.14, blue: 0.21, alpha: 1.0)
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: s),
            end: CGPoint(x: 0, y: 0),
            options: []
        )
    }
    ctx.restoreGState()

    // Subtle cyan border
    ctx.setStrokeColor(CGColor(red: 0.25, green: 0.80, blue: 0.98, alpha: 0.45))
    ctx.setLineWidth(max(1.0, s * 0.018))
    addRoundedRect(ctx, rect: cardRect, radius: corner)
    ctx.strokePath()

    // Back card
    let backCard = CGRect(x: s * 0.26, y: s * 0.30, width: s * 0.38, height: s * 0.44)
    ctx.setFillColor(CGColor(red: 0.18, green: 0.62, blue: 0.82, alpha: 0.38))
    addRoundedRect(ctx, rect: backCard, radius: s * 0.06)
    ctx.fillPath()

    // Front cyan card
    let frontCard = CGRect(x: s * 0.36, y: s * 0.23, width: s * 0.38, height: s * 0.44)
    ctx.setFillColor(CGColor(red: 0.24, green: 0.80, blue: 0.98, alpha: 0.95))
    addRoundedRect(ctx, rect: frontCard, radius: s * 0.06)
    ctx.fillPath()

    // Snippet lines on front card
    ctx.setFillColor(CGColor(red: 0.03, green: 0.14, blue: 0.21, alpha: 0.85))
    for i in 0..<3 {
        let lineY = frontCard.maxY - s * (0.12 + CGFloat(i) * 0.09)
        let lineW = frontCard.width * (i == 2 ? 0.46 : 0.66)
        let lineRect = CGRect(x: frontCard.minX + s * 0.065, y: lineY, width: lineW, height: max(1.5, s * 0.032))
        addRoundedRect(ctx, rect: lineRect, radius: s * 0.016)
        ctx.fillPath()
    }

    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain: "IconGen", code: 2)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) {
        throw NSError(domain: "IconGen", code: 3)
    }
}

for (filename, size) in specs {
    try renderPNG(size: size, to: iconsetURL.appendingPathComponent(filename))
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetURL.path, "-o", outputIcnsPath]
try process.run()
process.waitUntilExit()

try? fileManager.removeItem(at: iconsetURL)
if process.terminationStatus != 0 {
    fputs("iconutil failed with status \(process.terminationStatus)\n", stderr)
    exit(process.terminationStatus)
}
print("Generated \(outputIcnsPath)")
