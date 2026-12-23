// Draws the logo: oatmeal with broccoli, peas and a thousand-year duck egg.
//
//   swift scripts/make-icon.swift <folder>    writes AppIcon.icns, MenuIcon.png and AppIcon.png (a preview)
//
// The finished files are kept in Resources, so building the app doesn't run this.
import AppKit

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
}

func fill(_ path: NSBezierPath, _ top: UInt32, _ bottom: UInt32) {
    NSGradient(starting: color(top), ending: color(bottom))!.draw(in: path, angle: -90)
}

func grouped(_ body: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    body()
    NSGraphicsContext.restoreGraphicsState()
}

func shadow(_ blur: CGFloat, _ down: CGFloat, _ alpha: CGFloat) {
    let shadow = NSShadow()
    shadow.shadowBlurRadius = blur
    shadow.shadowOffset = NSSize(width: 0, height: -down)
    shadow.shadowColor = color(0x2A1606, alpha)
    shadow.set()
}

func turned(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat, _ scale: CGFloat = 1, _ body: () -> Void) {
    grouped {
        let move = NSAffineTransform()
        move.translateX(by: x, yBy: y)
        move.rotate(byDegrees: degrees)
        move.scale(by: scale)
        move.concat()
        body()
    }
}

/// The same "random" spots every time, so the picture never changes between runs.
struct Spots {
    var state: UInt64
    mutating func next(_ range: ClosedRange<CGFloat>) -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return range.lowerBound + CGFloat(state >> 33) / CGFloat(UInt64(1) << 31) * (range.upperBound - range.lowerBound)
    }
}

func pea(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    grouped { shadow(r * 0.5, r * 0.25, 0.45); fill(oval(x, y, r, r), 0xA6DB4F, 0x5C9F24) }
    color(0xF0FFC8, 0.75).setFill()
    oval(x - r * 0.32, y + r * 0.38, r * 0.26, r * 0.18).fill()
}

/// Stem down, crown up, about 200 wide.
func broccoli() {
    let stem = NSBezierPath()
    stem.move(to: NSPoint(x: -26, y: -96))
    stem.curve(to: NSPoint(x: -62, y: 20), controlPoint1: NSPoint(x: -24, y: -50), controlPoint2: NSPoint(x: -36, y: -18))
    stem.line(to: NSPoint(x: 62, y: 20))
    stem.curve(to: NSPoint(x: 26, y: -96), controlPoint1: NSPoint(x: 36, y: -18), controlPoint2: NSPoint(x: 24, y: -50))
    stem.curve(to: NSPoint(x: -26, y: -96), controlPoint1: NSPoint(x: 14, y: -108), controlPoint2: NSPoint(x: -14, y: -108))
    grouped { shadow(16, 8, 0.45); fill(stem, 0xA9CF6B, 0xCDE59A) }
    let puffs: [(CGFloat, CGFloat, CGFloat)] = [
        (-78, 22, 38), (78, 22, 38), (-34, 10, 36), (34, 10, 36), (-56, 66, 44), (56, 66, 44), (0, 90, 50), (0, 42, 46),
    ]
    grouped { shadow(14, 6, 0.4); color(0x2F6B1F).setFill(); for (x, y, r) in puffs { oval(x, y, r, r).fill() } }
    var spots = Spots(state: 7)
    for (x, y, r) in puffs {
        fill(oval(x, y, r - 2, r - 2), 0x5DA838, 0x2F7322)
        for _ in 0..<16 {
            let angle = spots.next(0...(2 * .pi)), far = spots.next(0...(r * 0.78)), size = spots.next(4...8)
            color(far * sin(angle) > 0 ? 0x86C955 : 0x3F8A2B, 0.85).setFill()
            oval(x + cos(angle) * far, y + sin(angle) * far, size, size).fill()
        }
    }
}

/// Half a thousand-year egg, cut side up: dark amber jelly around a creamy grey-green yolk.
func egg() {
    func shape(_ s: CGFloat) -> NSBezierPath {
        let p = NSBezierPath()
        p.move(to: NSPoint(x: 0, y: 138 * s))
        p.curve(to: NSPoint(x: 112 * s, y: -14 * s), controlPoint1: NSPoint(x: 70 * s, y: 138 * s), controlPoint2: NSPoint(x: 112 * s, y: 62 * s))
        p.curve(to: NSPoint(x: 0, y: -124 * s), controlPoint1: NSPoint(x: 112 * s, y: -80 * s), controlPoint2: NSPoint(x: 64 * s, y: -124 * s))
        p.curve(to: NSPoint(x: -112 * s, y: -14 * s), controlPoint1: NSPoint(x: -64 * s, y: -124 * s), controlPoint2: NSPoint(x: -112 * s, y: -80 * s))
        p.curve(to: NSPoint(x: 0, y: 138 * s), controlPoint1: NSPoint(x: -112 * s, y: 62 * s), controlPoint2: NSPoint(x: -70 * s, y: 138 * s))
        p.close()
        return p
    }
    grouped { shadow(22, 12, 0.55); color(0x2A1206).setFill(); shape(1).fill() }
    // Jelly: nearly black near the yolk, glowing amber at the edge where light comes through.
    NSGradient(colorsAndLocations: (color(0x2B1108), 0), (color(0x4A1E0B), 0.62), (color(0x9A4A14), 0.86), (color(0xE0912F), 1))!
        .draw(in: shape(0.96), relativeCenterPosition: NSPoint(x: 0, y: -0.05))
    // Yolk: soft rings, dark outside, pale in the middle, with a runny centre.
    let rings: [(CGFloat, UInt32)] = [(80, 0x26301F), (74, 0x4D5B3B), (63, 0x76834F), (50, 0x98A267), (37, 0xB4B87C)]
    for (r, hex) in rings { color(hex).setFill(); oval(2, -8, r, r * 0.96).fill() }
    color(0x5E6B40).setFill()
    oval(6, -12, 21, 17).fill()
    color(0xFFFFFF, 0.35).setFill()
    turned(-30, 26, 38) { oval(0, 0, 20, 7).fill() }
    color(0xFFE9C6, 0.8).setFill()
    turned(-66, 66, 50) { oval(0, 0, 32, 8).fill() }
}

func oat(_ x: CGFloat, _ y: CGFloat, _ degrees: CGFloat, _ size: CGFloat) {
    turned(x, y, degrees, size) {
        grouped { shadow(5, 3, 0.25); fill(oval(0, 0, 25, 16), 0xFBEFD2, 0xE3C893) }
        color(0xB98F55, 0.7).setStroke()
        let crease = NSBezierPath()
        crease.move(to: NSPoint(x: -17, y: 0)); crease.line(to: NSPoint(x: 17, y: 0))
        crease.lineWidth = 2.5; crease.stroke()
    }
}

/// 1024 x 1024.
func appIcon() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    grouped { shadow(24, 10, 0.35); color(0xF26B4E).setFill(); tile.fill() }
    fill(tile, 0xFF9A6B, 0xE2543F)
    tile.addClip()

    // The bowl, from slightly above.
    let bowl = NSBezierPath()
    bowl.move(to: NSPoint(x: 164, y: 530))
    bowl.curve(to: NSPoint(x: 400, y: 186), controlPoint1: NSPoint(x: 172, y: 360), controlPoint2: NSPoint(x: 262, y: 220))
    bowl.line(to: NSPoint(x: 624, y: 186))
    bowl.curve(to: NSPoint(x: 860, y: 530), controlPoint1: NSPoint(x: 762, y: 220), controlPoint2: NSPoint(x: 852, y: 360))
    bowl.close()
    grouped { shadow(40, 22, 0.5); fill(bowl, 0x2F6FA8, 0x173F6B) }
    grouped { bowl.addClip(); color(0xFFFFFF, 0.16).setFill(); turned(262, 370, -62) { oval(0, 0, 130, 20).fill() } }
    fill(oval(512, 540, 356, 222), 0xF7FBFF, 0xB9D2E8)
    fill(oval(512, 536, 330, 200), 0x24588A, 0x3D7FB8)

    // The oatmeal.
    let oatmeal = oval(512, 528, 318, 190)
    fill(oatmeal, 0xF3E0B9, 0xDDBF87)
    grouped {
        oatmeal.addClip()
        var spots = Spots(state: 21)
        for _ in 0..<95 {
            oat(spots.next(190...834), spots.next(335...720), spots.next(0...180), spots.next(0.75...1.15))
        }
    }

    turned(372, 622, 14, 1.12) { broccoli() }
    turned(520, 690, -6, 0.86) { broccoli() }
    turned(640, 556, -24, 1.12) { egg() }
    for (x, y) in [(300, 470), (352, 432), (410, 470), (366, 494), (456, 414), (498, 462), (548, 398), (462, 516), (738, 424), (784, 480), (690, 398), (246, 520)] as [(CGFloat, CGFloat)] {
        pea(x, y, 29)
    }
}

/// 36 x 36, shown at 18 points: only what's still readable at that size.
func menuIcon() {
    turned(0, 0, 0, 36.0 / 360) {
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(52, 222, 40), (146, 224, 40), (98, 270, 50), (98, 218, 46)]
        color(0x2F7D25).setFill()
        for (x, y, r) in puffs { oval(x, y, r, r).fill() }
        color(0x69B843).setFill()
        for (x, y, r) in puffs { oval(x - 6, y + 9, r * 0.6, r * 0.55).fill() }

        turned(238, 226, -16, 0.86) {
            color(0x5A2A10).setFill(); oval(0, 0, 100, 124).fill()
            color(0xC87A2C).setStroke(); let rim = oval(0, 0, 92, 116); rim.lineWidth = 15; rim.stroke()
            color(0x98A56A).setFill(); oval(0, -6, 48, 50).fill()
        }
        color(0xF1DBAE).setFill(); oval(180, 170, 158, 40).fill()
        for (x, y) in [(84, 176), (150, 158), (222, 172), (290, 164)] as [(CGFloat, CGFloat)] {
            color(0x6DB52E).setFill(); oval(x, y, 25, 25).fill()
        }
        let bowl = NSBezierPath()
        bowl.move(to: NSPoint(x: 10, y: 168))
        bowl.curve(to: NSPoint(x: 126, y: 14), controlPoint1: NSPoint(x: 16, y: 86), controlPoint2: NSPoint(x: 62, y: 30))
        bowl.line(to: NSPoint(x: 234, y: 14))
        bowl.curve(to: NSPoint(x: 350, y: 168), controlPoint1: NSPoint(x: 298, y: 30), controlPoint2: NSPoint(x: 344, y: 86))
        bowl.curve(to: NSPoint(x: 10, y: 168), controlPoint1: NSPoint(x: 270, y: 116), controlPoint2: NSPoint(x: 90, y: 116))
        bowl.close()
        fill(bowl, 0x4F9BDB, 0x2A6CAB)
    }
}

func png(_ pixels: Int, points: CGFloat? = nil, from design: CGFloat, _ draw: () -> Void) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    grouped {
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current!.imageInterpolation = .high
        turned(0, 0, 0, CGFloat(pixels) / design, draw)
    }
    if let points { rep.size = NSSize(width: points, height: points) }
    return rep.representation(using: .png, properties: [:])!
}

let folder = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon-\(getpid()).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }
for size in [16, 32, 128, 256, 512] {
    try png(size, from: 1024, appIcon).write(to: iconset.appendingPathComponent("icon_\(size)x\(size).png"))
    try png(size * 2, from: 1024, appIcon).write(to: iconset.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", folder.appendingPathComponent("AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { fatalError("iconutil failed") }
try png(36, points: 18, from: 36, menuIcon).write(to: folder.appendingPathComponent("MenuIcon.png"))
try png(1024, from: 1024, appIcon).write(to: folder.appendingPathComponent("AppIcon.png"))
