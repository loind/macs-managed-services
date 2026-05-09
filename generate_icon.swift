import AppKit

let sourceURL = URL(fileURLWithPath: "/Users/loind/.claude/image-cache/53929018-5395-47d8-942c-f993a547187d/1.png")
let outputDir = URL(fileURLWithPath: "/Users/loind/Downloads/tmp/ai/local-mac-services/Assets.xcassets/AppIcon.appiconset")

guard let srcImage = NSImage(contentsOf: sourceURL) else {
    print("Cannot load source image")
    exit(1)
}

// Sizes needed for macOS app icon
let sizes: [(size: Int, suffix: String)] = [
    (16, ""), (16, "@2x"), (32, ""), (32, "@2x"),
    (128, ""), (128, "@2x"), (256, ""), (256, "@2x"),
    (512, ""), (512, "@2x")
]

func makeSquareImage(from image: NSImage, targetSize: Int) -> NSImage {
    let rect = NSRect(x: 0, y: 0, width: CGFloat(targetSize), height: CGFloat(targetSize))
    let newImage = NSImage(size: rect.size)
    newImage.lockFocus()
    NSColor.clear.setFill()
    rect.fill()

    // Center the image
    let srcSize = image.size
    let ts = CGFloat(targetSize)
    let drawWidth = min(ts, srcSize.width)
    let drawHeight = min(ts, srcSize.height)
    let x = (ts - drawWidth) / 2
    let y = (ts - drawHeight) / 2
    let drawRect = NSRect(x: x, y: y, width: drawWidth, height: drawHeight)
    image.draw(in: drawRect)
    newImage.unlockFocus()
    return newImage
}

for (size, suffix) in sizes {
    let filename = "icon_\(size)x\(size)\(suffix).png"
    let destURL = outputDir.appendingPathComponent(filename)
    let squareImage = makeSquareImage(from: srcImage, targetSize: size)

    guard let tiff = squareImage.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else {
        print("Failed to generate \(filename)")
        continue
    }
    try png.write(to: destURL)
    print("✓ \(filename)")
}

// Generate Contents.json
let json: [String: Any] = [
    "images": sizes.map { (size: Int, suffix: String) -> [String: Any] in
        let scale = suffix == "@2x" ? "2x" : "1x"
        return [
            "size": "\(size)x\(size)",
            "idiom": "mac",
            "filename": "icon_\(size)x\(size)\(suffix).png",
            "scale": scale
        ]
    },
    "info": ["version": 1, "author": "xcode"]
]
let data = try JSONSerialization.data(withJSONObject: json, options: .prettyPrinted)
try data.write(to: outputDir.appendingPathComponent("Contents.json"))
print("✓ Contents.json")
print("\nDone!")
