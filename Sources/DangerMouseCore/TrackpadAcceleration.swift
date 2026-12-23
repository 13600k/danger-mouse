/// Which devices Danger Mouse may change, and what it sets.
public enum TrackpadAcceleration {
    /// The only device setting Danger Mouse ever writes. Mice use a different one.
    public static let key = "HIDTrackpadAcceleration"

    /// macOS stores a speed of 1 as 65536. A speed of -1 means no acceleration.
    public static let off: Int32 = -65536

    /// Every input device describes itself with two numbers. Trackpads are 13 and 12, mice are 1 and 2.
    public static func isTrackpad(usagePage: Int?, usage: Int?) -> Bool { usagePage == 13 && usage == 12 }

    public static func value(forTrackingSpeed speed: Double) -> Int32 { Int32(speed * 65536) }
}
