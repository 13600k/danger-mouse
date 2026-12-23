import AppKit

let bundleID = "local.danger-mouse"

if CommandLine.arguments.contains("--check") {
    exit(Diagnostics.run(bundleID: bundleID))
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// Two copies would each reverse the wheel and cancel each other out.
if NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains(where: { $0.processIdentifier != getpid() }) {
    let alert = NSAlert()
    alert.messageText = "Danger Mouse is already running"
    alert.informativeText = "Look for the bowl of oatmeal in the menu bar."
    app.activate(ignoringOtherApps: true)
    alert.runModal()
    exit(0)
}

let menu = StatusMenu()
app.delegate = menu
app.run()
