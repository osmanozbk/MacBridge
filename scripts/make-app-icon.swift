import AppKit

// Original geometric artwork, no external assets or SF Symbols.
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let context = NSGraphicsContext(bitmapImageRep: bitmap)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
let background = NSBezierPath(roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896), xRadius: 190, yRadius: 190)
NSGradient(starting: NSColor(calibratedRed: 0.16, green: 0.48, blue: 0.95, alpha: 1),
           ending: NSColor(calibratedRed: 0.08, green: 0.16, blue: 0.43, alpha: 1))!.draw(in: background, angle: -70)
func screen(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, front: Bool) {
    let bezel = NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: 28, yRadius: 28)
    NSColor.white.withAlphaComponent(front ? 1 : 0.55).setFill(); bezel.fill()
    let inner = NSBezierPath(roundedRect: NSRect(x: x + 17, y: y + 30, width: width - 34, height: height - 47), xRadius: 13, yRadius: 13)
    NSColor(calibratedRed: front ? 0.19 : 0.13, green: front ? 0.62 : 0.36, blue: 0.90, alpha: 1).setFill(); inner.fill()
    NSColor.white.withAlphaComponent(front ? 1 : 0.55).setFill()
    NSBezierPath(roundedRect: NSRect(x: x + width / 2 - 24, y: y - 51, width: 48, height: 54), xRadius: 5, yRadius: 5).fill()
    NSBezierPath(roundedRect: NSRect(x: x + width / 2 - 85, y: y - 62, width: 170, height: 18), xRadius: 9, yRadius: 9).fill()
}
screen(x: 170, y: 433, width: 438, height: 316, front: false)
screen(x: 408, y: 276, width: 438, height: 316, front: true)
NSGraphicsContext.restoreGraphicsState()
let image = NSImage(size: NSSize(width: 1024, height: 1024)); image.addRepresentation(bitmap)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let target = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: target)
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try target.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
    }
}
