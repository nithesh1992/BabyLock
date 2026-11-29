import AppKit
import BabyLockArt
import Foundation

// Usage:
//   RenderIcon <out.png> [size]           -> app icon PNG (default 1024px)
//   RenderIcon --menu <out.png> <locked>  -> enlarged menu-bar icon preview

enum RenderError: Error, CustomStringConvertible {
    case usage
    case invalidSize(String)
    case bitmapCreationFailed
    case pngEncodingFailed

    var description: String {
        switch self {
        case .usage:
            return """
            Usage:
              RenderIcon <out.png> [size]
              RenderIcon --menu <out.png> <true|false>
            """
        case .invalidSize(let value):
            return "Invalid icon size: '\(value)'. Expected a positive integer."
        case .bitmapCreationFailed:
            return "Failed to allocate bitmap image representation."
        case .pngEncodingFailed:
            return "Failed to encode rendered bitmap as PNG."
        }
    }
}

func saveBitmap(size: Int, to path: String, draw: () -> Void) throws {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else {
        throw RenderError.bitmapCreationFailed
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    draw()
    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw RenderError.pngEncodingFailed
    }
    try pngData.write(to: URL(fileURLWithPath: path))
}

func run() throws {
    let args = CommandLine.arguments
    guard args.count >= 2 else { throw RenderError.usage }

    if args[1] == "--menu" {
        guard args.count >= 4 else { throw RenderError.usage }
        let outPath = args[2]
        let locked = args[3].lowercased() == "true"
        try saveBitmap(size: 180, to: outPath) {
            NSColor.white.setFill()
            NSRect(x: 0, y: 0, width: 180, height: 180).fill()
            Art.menuBaby(locked: locked).draw(in: NSRect(x: 0, y: 0, width: 180, height: 180))
        }
    } else {
        let outPath = args[1]
        let size: Int
        if args.count >= 3 {
            guard let parsed = Int(args[2]), parsed > 0 else {
                throw RenderError.invalidSize(args[2])
            }
            size = parsed
        } else {
            size = 1024
        }
        try saveBitmap(size: size, to: outPath) {
            Art.drawAppIcon(size: CGFloat(size))
        }
    }
}

do {
    try run()
} catch {
    fputs("RenderIcon error: \(error)\n", stderr)
    exit(1)
}
