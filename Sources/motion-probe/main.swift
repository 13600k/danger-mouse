import AppKit
import MotionStats

/// Measures how smoothly mouse movement reaches an app, with Danger Mouse running and then without it.
/// It only sees movement over its own window, so it needs no permissions.
@MainActor
final class Probe: NSObject, NSApplicationDelegate {
    private static let seconds = 10.0
    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 760, height: 520), styleMask: [.titled, .closable], backing: .buffered, defer: false)
    private let text = NSTextField(wrappingLabelWithString: "")
    private let button = NSButton(title: "Start", target: nil, action: nil)
    private var results: [String] = []
    private var recording = false
    private var start = 0.0
    private var arrivals: [Double] = []
    private var delays: [Double] = []

    private var withApp: Bool { results.isEmpty }
    private var appIsRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "local.danger-mouse").isEmpty
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSEvent.isMouseCoalescingEnabled = false // ask for every movement, as a game would
        text.frame = NSRect(x: 30, y: 90, width: 700, height: 400)
        text.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        text.isSelectable = true
        button.frame = NSRect(x: 320, y: 30, width: 120, height: 36)
        button.target = self
        button.action = #selector(begin)
        window.title = "Danger Mouse smoothness test"
        window.contentView?.addSubview(text)
        window.contentView?.addSubview(button)
        window.acceptsMouseMovedEvents = true
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        let movement: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        NSEvent.addLocalMonitorForEvents(matching: movement) { [weak self] event in
            MainActor.assumeIsolated { self?.record(event) }
            return event
        }
        showInstructions()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func showInstructions(problem: String = "") {
        let condition = withApp ? "Make sure Danger Mouse is RUNNING." : "Now QUIT Danger Mouse from its menu."
        text.stringValue = """
            Round \(results.count + 1) of 2

            \(condition)
            Press Start, then keep circling the mouse quickly over this window for 10 seconds.
            Hold the right button for some of it, like moving a game camera.
            Don't pause: a pause counts as a stall.

            \(problem)
            """
    }

    @objc private func begin() {
        guard appIsRunning == withApp else {
            return showInstructions(problem: withApp ? "Danger Mouse isn't running yet." : "Danger Mouse is still running.")
        }
        arrivals = []
        delays = []
        arrivals.reserveCapacity(100_000)
        delays.reserveCapacity(100_000)
        button.isEnabled = false
        text.stringValue = "Keep moving…"
        recording = true
        start = ProcessInfo.processInfo.systemUptime
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.seconds) { self.finish() }
    }

    private func record(_ event: NSEvent) {
        guard recording else { return }
        let now = ProcessInfo.processInfo.systemUptime
        arrivals.append(now * 1000)
        delays.append((now - event.timestamp) * 1000)
    }

    private func finish() {
        recording = false
        button.isEnabled = true
        let gaps = MotionStats(milliseconds: zip(arrivals.dropFirst(), arrivals).map { $0 - $1 }, stallThreshold: 12)
        let delay = MotionStats(milliseconds: delays, stallThreshold: 12)
        func ms(_ value: Double) -> String { String(format: "%7.2f ms", value) }
        results.append("""
            Danger Mouse \(withApp ? "RUNNING" : "NOT RUNNING")
              Movements per second: \(Int(Double(arrivals.count) / Self.seconds))
              Gap between them:     typical \(ms(gaps.median))   slowest 1% \(ms(gaps.p99))   longest \(ms(gaps.longest))
              Delivery delay:       typical \(ms(delay.median))   slowest 1% \(ms(delay.p99))   longest \(ms(delay.longest))
              Stalls over 12 ms:    \(gaps.stalls)
            """)
        guard results.count == 2 else { return showInstructions() }
        let report = results.joined(separator: "\n\n")
        print(report)
        text.stringValue = report + "\n\nThe two should be about the same. You can select and copy this text."
        button.isHidden = true
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let probe = Probe()
app.delegate = probe
app.run()
