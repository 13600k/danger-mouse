import AppKit
import DangerMouseCore

/// `DangerMouse --check` reports what macOS itself says about the running app's event tap.
enum Diagnostics {
    /// Returns 0 if the running app receives only scroll events, 1 if it receives more, 2 if it isn't filtering.
    static func run(bundleID: String) -> Int32 {
        let taps = installedTaps()
        let ours = taps.filter { $0.tappingProcess != getpid() && bundle(of: $0) == bundleID }

        print("Scroll filter")
        for tap in ours {
            print("  Receives:         \(tap.eventsOfInterest == TapMask.scrollOnly ? "scroll events only" : "MORE THAN SCROLL EVENTS")")
            print("  Switched on:      \(tap.enabled ? "yes" : "no")")
            print("  Time per event:   \(microseconds(tap.avgUsecLatency)) average, \(microseconds(tap.maxUsecLatency)) worst since the last check")
        }
        if ours.isEmpty { print("  Not running, switched off, or waiting for permission") }

        print("\nSystem Settings")
        print("  Natural scrolling:  \(AppleSettings.naturalScrolling ? "on" : "off")")
        print("  Mouse acceleration: \(AppleSettings.mouseAccelerationIsOff ? "off" : "on")")

        print("\nApps that receive every mouse movement")
        let motion = taps.filter { $0.enabled && TapMask.includesMotion($0.eventsOfInterest) }
        for tap in motion {
            print("  \(name(of: tap)): \(tap.options == .listenOnly ? "listens only" : "can delay movement")")
        }
        if motion.isEmpty { print("  None") }

        if ours.isEmpty { return 2 }
        return ours.allSatisfy { $0.eventsOfInterest == TapMask.scrollOnly } ? 0 : 1
    }

    private static func installedTaps() -> [CGEventTapInformation] {
        // Every call resets the worst-case times, so ask once with room to spare instead of counting first.
        var taps = [CGEventTapInformation](repeating: CGEventTapInformation(), count: 512)
        var count: UInt32 = 0
        guard CGGetEventTapList(UInt32(taps.count), &taps, &count) == .success else { return [] }
        return Array(taps.prefix(Int(count)))
    }

    private static func bundle(of tap: CGEventTapInformation) -> String? {
        NSRunningApplication(processIdentifier: tap.tappingProcess)?.bundleIdentifier
    }

    private static func name(of tap: CGEventTapInformation) -> String {
        if let name = NSRunningApplication(processIdentifier: tap.tappingProcess)?.localizedName { return name }
        var buffer = [UInt8](repeating: 0, count: 256)
        let length = proc_name(tap.tappingProcess, &buffer, UInt32(buffer.count))
        return length > 0 ? String(decoding: buffer.prefix(Int(length)), as: UTF8.self) : "process \(tap.tappingProcess)"
    }

    private static func microseconds(_ value: Float) -> String { String(format: "%.0f µs", value) }
}
