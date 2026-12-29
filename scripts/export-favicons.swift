// Run from the repository root:
// swift -module-cache-path /tmp/blog-swift-cache scripts/export-favicons.swift
import AppKit
import Foundation

guard let logo = NSImage(contentsOfFile: "assets/images/redwood-cone-logo-refined.png") else {
    fatalError("Could not open assets/images/redwood-cone-logo-refined.png")
}

func png(size: Int, paper: Bool = false, rounded: Bool = false) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size,
        pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    if paper {
        NSColor(srgbRed: 247/255, green: 243/255, blue: 233/255, alpha: 1).setFill()
        if rounded {
            let radius = CGFloat(size) * 0.18
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        } else {
            rect.fill()
        }
    }
    let inset = paper ? CGFloat(size) * 0.04 : 0
    logo.draw(in: rect.insetBy(dx: inset, dy: inset), from: .zero, operation: .sourceOver, fraction: 1)
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])!
}

let sizes = [16, 32, 48]
let icons = sizes.map { png(size: $0, paper: true, rounded: true) }
for (size, data) in zip(sizes, icons) {
    try data.write(to: URL(fileURLWithPath: "static/favicon-\(size)x\(size).png"))
}
try png(size: 180, paper: true).write(to: URL(fileURLWithPath: "static/apple-touch-icon.png"))
try png(size: 512).write(to: URL(fileURLWithPath: "static/redwood-cone-logo.png"))

// Self-contained SVG: exact ivory background and the existing cone artwork.
let coneData = try Data(contentsOf: URL(fileURLWithPath: "static/redwood-cone-logo.png"))
let svg = """
<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100">
  <rect width="100" height="100" rx="18" fill="#f7f3e9"/>
  <image x="4" y="4" width="92" height="92" href="data:image/png;base64,\(coneData.base64EncodedString())"/>
</svg>
"""
try svg.write(toFile: "static/favicon.svg", atomically: true, encoding: .utf8)

// ICO directory with PNG-encoded 16, 32 and 48 pixel entries.
var ico = Data()
func le(_ value: Int, _ bytes: Int) {
    for shift in 0..<bytes { ico.append(UInt8((value >> (shift * 8)) & 255)) }
}
le(0, 2); le(1, 2); le(sizes.count, 2)
var offset = 6 + 16 * sizes.count
for (size, data) in zip(sizes, icons) {
    le(size, 1); le(size, 1); le(0, 1); le(0, 1)
    le(1, 2); le(32, 2); le(data.count, 4); le(offset, 4)
    offset += data.count
}
for data in icons { ico.append(data) }
try ico.write(to: URL(fileURLWithPath: "static/favicon.ico"))
print("Exported rounded ivory SVG, favicon PNGs, ICO, Apple touch icon and transparent header logo.")
