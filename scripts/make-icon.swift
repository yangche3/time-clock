// Draws the app icon (a clock on a rounded square) and writes Resources/AppIcon.icns.
// Run from the project root:  swift scripts/make-icon.swift
import AppKit

let canvas: CGFloat = 1024

func drawIcon(in ctx: CGContext) {
    // Apple's macOS icon grid: an 824pt rounded square centered on a 1024 canvas.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
    let rgb = CGColorSpaceCreateDeviceRGB()

    // Drop shadow under the tile.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28,
                  color: CGColor(gray: 0, alpha: 0.35))
    ctx.addPath(tilePath)
    ctx.setFillColor(CGColor(srgbRed: 0.10, green: 0.35, blue: 0.85, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // Blue gradient background.
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let bg = CGGradient(colorsSpace: rgb, colors: [
        CGColor(srgbRed: 0.33, green: 0.62, blue: 1.00, alpha: 1),
        CGColor(srgbRed: 0.10, green: 0.33, blue: 0.82, alpha: 1),
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: tile.maxY),
                           end: CGPoint(x: 512, y: tile.minY), options: [])
    ctx.restoreGState()

    // Clock face.
    let center = CGPoint(x: 512, y: 512)
    let faceRadius: CGFloat = 300
    let face = CGRect(x: center.x - faceRadius, y: center.y - faceRadius,
                      width: faceRadius * 2, height: faceRadius * 2)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24,
                  color: CGColor(gray: 0, alpha: 0.30))
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.fillEllipse(in: face)
    ctx.restoreGState()

    // Subtle inner shading on the face.
    ctx.saveGState()
    ctx.addEllipse(in: face)
    ctx.clip()
    let shade = CGGradient(colorsSpace: rgb, colors: [
        CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
        CGColor(srgbRed: 0.90, green: 0.93, blue: 0.97, alpha: 1),
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(shade, start: CGPoint(x: 512, y: face.maxY),
                           end: CGPoint(x: 512, y: face.minY), options: [])
    ctx.restoreGState()

    // Rim.
    ctx.setStrokeColor(CGColor(srgbRed: 0.08, green: 0.22, blue: 0.55, alpha: 1))
    ctx.setLineWidth(22)
    ctx.strokeEllipse(in: face.insetBy(dx: 11, dy: 11))

    // Hour ticks: long at 12/3/6/9, short elsewhere.
    let tickColor = CGColor(srgbRed: 0.12, green: 0.16, blue: 0.24, alpha: 1)
    ctx.setStrokeColor(tickColor)
    ctx.setLineCap(.round)
    for hour in 0..<12 {
        let angle = CGFloat(hour) / 12 * 2 * .pi
        let major = hour % 3 == 0
        let outer = faceRadius - 52
        let inner = outer - (major ? 46 : 26)
        ctx.setLineWidth(major ? 18 : 11)
        ctx.move(to: CGPoint(x: center.x + sin(angle) * inner, y: center.y + cos(angle) * inner))
        ctx.addLine(to: CGPoint(x: center.x + sin(angle) * outer, y: center.y + cos(angle) * outer))
        ctx.strokePath()
    }

    // Hands at 10:10.
    func hand(angleFromTwelve: CGFloat, length: CGFloat, width: CGFloat, color: CGColor) {
        ctx.setStrokeColor(color)
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.move(to: center)
        ctx.addLine(to: CGPoint(x: center.x + sin(angleFromTwelve) * length,
                                y: center.y + cos(angleFromTwelve) * length))
        ctx.strokePath()
    }
    let hourAngle = (10 + 10.0 / 60) / 12 * 2 * CGFloat.pi
    let minuteAngle = 10.0 / 60 * 2 * CGFloat.pi
    hand(angleFromTwelve: hourAngle, length: 140, width: 30, color: tickColor)
    hand(angleFromTwelve: minuteAngle, length: 205, width: 22, color: tickColor)

    // Orange second hand, like a stopwatch.
    let orange = CGColor(srgbRed: 1.0, green: 0.55, blue: 0.10, alpha: 1)
    let secondAngle = 0.62 * 2 * CGFloat.pi
    ctx.setStrokeColor(orange)
    ctx.setLineWidth(9)
    ctx.move(to: CGPoint(x: center.x - sin(secondAngle) * 50, y: center.y - cos(secondAngle) * 50))
    ctx.addLine(to: CGPoint(x: center.x + sin(secondAngle) * 225, y: center.y + cos(secondAngle) * 225))
    ctx.strokePath()

    // Center cap.
    ctx.setFillColor(orange)
    ctx.fillEllipse(in: CGRect(x: center.x - 24, y: center.y - 24, width: 48, height: 48))
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.fillEllipse(in: CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
}

func renderPNG(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let gc = NSGraphicsContext(bitmapImageRep: rep)!
    let ctx = gc.cgContext
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(size) / canvas, y: CGFloat(size) / canvas)
    drawIcon(in: ctx)
    gc.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let iconset = URL(fileURLWithPath: NSTemporaryDirectory())
    .appendingPathComponent("AppIcon-\(UUID().uuidString).iconset")
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

for base in [16, 32, 128, 256, 512] {
    try renderPNG(size: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try renderPNG(size: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}

let output = URL(fileURLWithPath: "Resources/AppIcon.icns")
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try iconutil.run()
iconutil.waitUntilExit()
try? fm.removeItem(at: iconset)

guard iconutil.terminationStatus == 0 else {
    FileHandle.standardError.write("iconutil failed\n".data(using: .utf8)!)
    exit(1)
}

// A preview PNG, handy for the README.
try renderPNG(size: 512).write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
print("Wrote \(output.path) and Resources/AppIcon.png")
