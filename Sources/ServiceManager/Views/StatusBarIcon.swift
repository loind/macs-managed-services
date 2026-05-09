import SwiftUI
import AppKit
import ServiceManagerCore

struct YinYangIcon: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(nsImage: Self.render(dark: colorScheme == .dark))
            .renderingMode(.original)
    }

    private static func render(dark: Bool) -> NSImage {
        let fg: NSColor = dark ? .white : .black
        let bg: NSColor = dark ? .black : .white
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setShouldAntialias(true)
            ctx.interpolationQuality = .high
            let cx = rect.midX, cy = rect.midY
            let R = min(rect.width, rect.height) / 2 - 0.5
            let r = R / 2
            let dot = R / 6

            ctx.setFillColor(bg.cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - R, y: cy - R, width: 2 * R, height: 2 * R))

            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: cy + R))
            ctx.addArc(center: CGPoint(x: cx, y: cy), radius: R,
                       startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
            ctx.addArc(center: CGPoint(x: cx, y: cy - r), radius: r,
                       startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
            ctx.addArc(center: CGPoint(x: cx, y: cy + r), radius: r,
                       startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
            ctx.closePath()
            ctx.setFillColor(fg.cgColor)
            ctx.fillPath()

            ctx.setFillColor(bg.cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - dot, y: cy + r - dot, width: 2 * dot, height: 2 * dot))
            ctx.setFillColor(fg.cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - dot, y: cy - r - dot, width: 2 * dot, height: 2 * dot))

            ctx.setStrokeColor(fg.cgColor)
            ctx.setLineWidth(0.75)
            ctx.strokeEllipse(in: CGRect(x: cx - R, y: cy - R, width: 2 * R, height: 2 * R))
            return true
        }
        img.isTemplate = false
        return img
    }
}

struct StatusBarIcon: View {
    @ObservedObject var appState: AppState
    var body: some View { YinYangIcon() }
}
