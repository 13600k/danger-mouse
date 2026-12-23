import CoreGraphics

/// Which kinds of input event a tap receives, as a bit mask.
public enum TapMask {
    /// The only events Danger Mouse asks macOS for.
    public static let scrollOnly: CGEventMask = 1 << CGEventType.scrollWheel.rawValue

    private static let motion: CGEventMask = [
        CGEventType.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ].reduce(0) { $0 | 1 << $1.rawValue }

    public static func includesMotion(_ mask: CGEventMask) -> Bool { mask & motion != 0 }
}
