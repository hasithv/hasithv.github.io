// Run from the repository root:
// swift -module-cache-path /tmp/blog-swift-cache scripts/export-favicons.swift
import AppKit
import Foundation

guard let logo = NSImage(contentsOfFile: "assets/images/redwood-cone-logo-refined.png") else {
    fatalError("Could not open assets/images/redwood-cone-logo-refined.png")
}

func png(size: Int, paper: Bool = false) -> Data {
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
        rect.fill()
    }
    logo.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])!
}

let sizes = [16, 32, 48]
let icons = sizes.map { png(size: $0) }
for (size, data) in zip(sizes, icons) {
    try data.write(to: URL(fileURLWithPath: "static/favicon-\(size)x\(size).png"))
}
try png(size: 180, paper: true).write(to: URL(fileURLWithPath: "static/apple-touch-icon.png"))
try png(size: 512).write(to: URL(fileURLWithPath: "static/redwood-cone-logo.png"))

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
print("Exported favicon PNGs, ICO, Apple touch icon and 512px logo.")
