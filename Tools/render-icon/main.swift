import AppKit

// Usage: render-icon <out.png> [size]           → app icon PNG
//        render-icon --menu <out.png> <locked>  → enlarged menu-bar icon preview
func save(_ size: Int, to path: String, _ draw: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let args = CommandLine.arguments
if args[1] == "--menu" {
    save(180, to: args[2]) {
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 180, height: 180).fill()
        Art.menuBaby(locked: args[3] == "true").draw(in: NSRect(x: 0, y: 0, width: 180, height: 180))
    }
} else {
    let size = args.count > 2 ? Int(args[2])! : 1024
    save(size, to: args[1]) { Art.drawAppIcon(size: CGFloat(size)) }
}
