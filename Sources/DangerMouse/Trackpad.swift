import DangerMouseCore
import Foundation
import IOKit
import IOKit.hidsystem

/// Apple doesn't document this function. The documented version isn't allowed to change trackpad acceleration.
@_silgen_name("IOHIDEventSystemClientCreate")
private func IOHIDEventSystemClientCreate(_ allocator: CFAllocator?) -> Unmanaged<IOHIDEventSystemClient>?

/// Changes one setting on the trackpad. macOS does the rest.
///
/// Nothing here receives input. It connects, changes the setting and disconnects, so it can't slow down
/// the trackpad or the mouse. Mice are skipped.
@MainActor
enum Trackpad {
    private static var appeared: (@MainActor () -> Void)?

    static func setAcceleration(_ value: Int32) {
        guard let client = IOHIDEventSystemClientCreate(nil)?.takeRetainedValue(),
              let devices = IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] else { return }
        for device in devices {
            let page = IOHIDServiceClientCopyProperty(device, kIOHIDPrimaryUsagePageKey as CFString) as? Int
            let usage = IOHIDServiceClientCopyProperty(device, kIOHIDPrimaryUsageKey as CFString) as? Int
            guard TrackpadAcceleration.isTrackpad(usagePage: page, usage: usage) else { continue }
            _ = IOHIDServiceClientSetProperty(device, TrackpadAcceleration.key as CFString, value as CFNumber)
        }
    }

    /// Calls `action` for the trackpad that's already there, and again whenever one is connected or reset.
    static func onAppear(_ action: @escaping @MainActor () -> Void) {
        appeared = action
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        IONotificationPortSetDispatchQueue(port, .main)
        var found: io_iterator_t = 0
        let result = IOServiceAddMatchingNotification(
            port, kIOMatchedNotification, IOServiceMatching("AppleMultitouchDevice"),
            { _, found in MainActor.assumeIsolated { Trackpad.report(found) } }, nil, &found)
        if result == KERN_SUCCESS { report(found) }
    }

    /// macOS only sends the next notification once this list has been read to the end.
    private static func report(_ found: io_iterator_t) {
        var any = false
        while case let device = IOIteratorNext(found), device != 0 {
            IOObjectRelease(device)
            any = true
        }
        if any { appeared?() }
    }
}
