import AppKit

let sourceURL = URL(fileURLWithPath: "/Users/loind/.claude/image-cache/53929018-5395-47d8-942c-f993a547187d/1.png")
guard let srcImage = NSImage(contentsOf: sourceURL) else {
    print("Cannot load source image"); exit(1)
}

let size = 22
let rect = CGRect(x: 0, y: 0, width: size, height: size)

// Render source into small grayscale image
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
rep.draw(in: rect, from: NSRect(origin: .zero, size: srcImage.size),
         operation: .sourceOver, fraction: 1.0, respectFlipped: false, hints: [:])

// Convert to template-friendly TIFF (grayscale, high contrast)
let tiffData = rep.representation(using: .tiff, properties: [:])!
let nsImage = NSImage(data: tiffData)!

// Make it a template image (system will apply tint color automatically)
nsImage.isTemplate = true

// Save as TIFF in Resources
let outURL = URL(fileURLWithPath: "/Users/loind/Downloads/tmp/ai/local-mac-services/Sources/ServiceManager/Resources/menuicon.tiff")
let outTiff = nsImage.tiffRepresentation!
try outTiff.write(to: outURL)
print("✓ menuicon.tiff generated (\(size)x\(size))")
