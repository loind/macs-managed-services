#!/usr/bin/env swift
import AppKit
import CoreGraphics

func drawIcon(size: CGFloat) -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high

        // squircle background (macOS Big Sur radius ≈ 22.37% of side)
        let radius = size * 0.2237
        let inset: CGFloat = size * 0.06
        let bgRect = rect.insetBy(dx: inset, dy: inset)
        let path = CGPath(roundedRect: bgRect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        // soft drop shadow (subtle)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.01),
                      blur: size * 0.025,
                      color: NSColor(white: 0, alpha: 0.18).cgColor)

        // background gradient: top white → bottom light gray
        ctx.addPath(path)
        ctx.clip()
        let colors = [
            NSColor(calibratedWhite: 1.0, alpha: 1.0).cgColor,
            NSColor(calibratedWhite: 0.92, alpha: 1.0).cgColor
        ] as CFArray
        let space = CGColorSpaceCreateDeviceRGB()
        let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1])!
        ctx.drawLinearGradient(gradient,
                               start: CGPoint(x: bgRect.midX, y: bgRect.maxY),
                               end: CGPoint(x: bgRect.midX, y: bgRect.minY),
                               options: [])
        ctx.restoreGState()

        // thin inner stroke for edge definition
        ctx.addPath(path)
        ctx.setStrokeColor(NSColor(white: 0, alpha: 0.08).cgColor)
        ctx.setLineWidth(max(1, size * 0.003))
        ctx.strokePath()

        // yin-yang centered
        let cx = rect.midX, cy = rect.midY
        let R = size * 0.32
        let r = R / 2
        let dot = R / 6

        ctx.beginPath()
        ctx.move(to: CGPoint(x: cx, y: cy + R))
        ctx.addArc(center: CGPoint(x: cx, y: cy), radius: R,
                   startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
        ctx.addArc(center: CGPoint(x: cx, y: cy - r), radius: r,
                   startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
        ctx.addArc(center: CGPoint(x: cx, y: cy + r), radius: r,
                   startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
        ctx.closePath()
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fillPath()

        // eyes
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - dot, y: cy + r - dot, width: 2 * dot, height: 2 * dot))
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - dot, y: cy - r - dot, width: 2 * dot, height: 2 * dot))

        // outer ring
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineWidth(max(1, size * 0.008))
        ctx.strokeEllipse(in: CGRect(x: cx - R, y: cy - R, width: 2 * R, height: 2 * R))

        return true
    }
    return img
}

func writePNG(_ image: NSImage, size: CGFloat, to url: URL) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                               pixelsWide: Int(size), pixelsHigh: Int(size),
                               bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 32)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

let args = CommandLine.arguments
guard args.count >= 2 else {
    print("usage: gen-icon.swift <output.iconset-dir>")
    exit(1)
}

let outDir = URL(fileURLWithPath: args[1])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let sizes: [(name: String, size: CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for (name, size) in sizes {
    let url = outDir.appendingPathComponent(name)
    let img = drawIcon(size: size)
    writePNG(img, size: size, to: url)
    print("✓ \(name)")
}
