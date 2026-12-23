import ApplicationServices
import DangerMouseCore
import Foundation

/// Receives scroll events from macOS and passes them on, reversing the ones from a mouse wheel.
///
/// The tap has its own thread, so a busy menu can never hold up scrolling. `port` is only used on
/// that thread, which is why nothing here needs a lock.
final class ScrollTap: @unchecked Sendable {
    private let runLoop: CFRunLoop
    private let onLost: @Sendable () -> Void
    private var port: CFMachPort?

    /// `onLost` is called if macOS refuses the tap or permission is taken away.
    init(onLost: @escaping @Sendable () -> Void) {
        self.onLost = onLost
        nonisolated(unsafe) var threadRunLoop: CFRunLoop?
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread {
            threadRunLoop = CFRunLoopGetCurrent()
            RunLoop.current.add(NSMachPort(), forMode: .common) // keeps the loop waiting while the tap is off
            ready.signal()
            while true { CFRunLoopRun() }
        }
        thread.name = "scroll"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        runLoop = threadRunLoop!
    }

    /// Turning it off removes the tap completely. Turning it on again also revives a stalled tap.
    func setEnabled(_ enabled: Bool) {
        CFRunLoopPerformBlock(runLoop, CFRunLoopMode.commonModes.rawValue) { [self] in
            enabled ? install() : remove()
        }
        CFRunLoopWakeUp(runLoop)
    }

    private func install() {
        if let port {
            CGEvent.tapEnable(tap: port, enable: true)
            if CGEvent.tapIsEnabled(tap: port) { return }
            remove() // macOS won't revive this one, so make a new one
        }
        guard let newPort = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: TapMask.scrollOnly, callback: handleEvent,
            userInfo: Unmanaged.passUnretained(self).toOpaque() // lives as long as the app
        ) else { return onLost() }
        port = newPort
        CFRunLoopAddSource(runLoop, CFMachPortCreateRunLoopSource(nil, newPort, 0), .commonModes)
    }

    private func remove() {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        CFMachPortInvalidate(port)
        self.port = nil
    }

    /// macOS switches a tap off if it responds too slowly or loses permission.
    fileprivate func recover() {
        guard port != nil else { return }
        if AXIsProcessTrusted() {
            install()
        } else {
            remove() // holding on to a tap without permission could block scrolling
            onLost()
        }
    }
}

private func handleEvent(
    _: CGEventTapProxy, type: CGEventType, event: CGEvent, context: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if type == .scrollWheel {
        ScrollFlipper.flipIfWheel(event)
    } else if let context {
        Unmanaged<ScrollTap>.fromOpaque(context).takeUnretainedValue().recover()
    }
    return Unmanaged.passUnretained(event)
}
