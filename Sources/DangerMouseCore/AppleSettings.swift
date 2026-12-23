import Foundation

/// Reads Apple's own mouse and trackpad settings. Danger Mouse never writes them.
public enum AppleSettings {
    public static var naturalScrolling: Bool { naturalScrolling(from: stored("com.apple.swipescrolldirection")) }
    public static var mouseAccelerationIsOff: Bool { mouseAccelerationIsOff(from: stored("com.apple.mouse.linear")) }
    public static var trackingSpeed: Double { trackingSpeed(from: stored("com.apple.trackpad.scaling")) }

    /// macOS stores nothing until the switch is first used, and natural scrolling starts on.
    static func naturalScrolling(from stored: Any?) -> Bool { (stored as? NSNumber)?.boolValue ?? true }

    /// "Linear" is Apple's name for no acceleration. It starts off, so acceleration starts on.
    static func mouseAccelerationIsOff(from stored: Any?) -> Bool { (stored as? NSNumber)?.boolValue ?? false }

    /// The trackpad's Tracking speed slider goes from 0 to 3. macOS stores nothing until it's first moved.
    static func trackingSpeed(from stored: Any?) -> Double {
        guard let speed = (stored as? NSNumber)?.doubleValue, (0...3).contains(speed) else { return 0.6875 }
        return speed
    }

    private static func stored(_ key: String) -> Any? {
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        return CFPreferencesCopyAppValue(key as CFString, kCFPreferencesAnyApplication)
    }
}
