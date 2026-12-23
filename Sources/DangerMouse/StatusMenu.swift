import AppKit
import ApplicationServices
import DangerMouseCore
import ServiceManagement

/// The menu bar icon, and the decisions about whether the scroll filter runs and trackpad acceleration is off.
@MainActor
final class StatusMenu: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let wantedKey = "standardScrolling"
    private static let noAccelerationKey = "noTrackpadAcceleration"
    private static let launchedBeforeKey = "launchedBefore"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let defaults = UserDefaults.standard
    private var state = FilterState.off
    private var permissionTimer: Timer?
    private var activity: NSObjectProtocol?
    private lazy var tap = ScrollTap { [weak self] in
        DispatchQueue.main.async { self?.filterWasLost() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: [Self.wantedKey: true, Self.noAccelerationKey: true])
        // Stops macOS from slowing down an app with no windows. The Mac can still sleep.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Handling scroll events")

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        let icon = NSImage(named: "MenuIcon")
        icon?.accessibilityDescription = "Danger Mouse"
        statusItem.button?.image = icon

        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            workspace.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(refresh),
            name: Notification.Name("SwipeScrollDirectionDidChangeNotification"), object: nil)

        refresh()
        Trackpad.onAppear { [weak self] in self?.trackpadAppeared() }
        if state == .needsPermission {
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
        if !defaults.bool(forKey: Self.launchedBeforeKey), Bundle.main.bundlePath.hasPrefix("/Applications/") {
            defaults.set(true, forKey: Self.launchedBeforeKey)
            try? SMAppService.mainApp.register()
        }
    }

    @objc private func refresh() {
        state = FilterState.resolve(
            wanted: defaults.bool(forKey: Self.wantedKey),
            permitted: AXIsProcessTrusted(),
            naturalScrolling: AppleSettings.naturalScrolling)
        tap.setEnabled(state == .active)
        showState()
        keepTrackpadAccelerationOff()
    }

    /// macOS forgets this setting whenever it resets the trackpad.
    @objc private func keepTrackpadAccelerationOff() {
        if defaults.bool(forKey: Self.noAccelerationKey) { Trackpad.setAcceleration(TrackpadAcceleration.off) }
    }

    /// macOS may still be setting up a trackpad that has just appeared, so repeat this a few times, then stop.
    private func trackpadAppeared() {
        for delay in [0, 0.5, 2, 5] {
            perform(#selector(keepTrackpadAccelerationOff), with: nil, afterDelay: delay)
        }
    }

    /// Goes through the 2-second timer instead of retrying at once, so a refusal can't become a busy loop.
    private func filterWasLost() {
        guard state == .active else { return }
        state = .needsPermission
        showState()
    }

    private func showState() {
        waitForPermission(state == .needsPermission)
        statusItem.button?.appearsDisabled = state != .active
    }

    /// macOS doesn't announce when permission is granted, so look every 2 seconds, only until it is.
    private func waitForPermission(_ waiting: Bool) {
        guard waiting else {
            permissionTimer?.invalidate()
            permissionTimer = nil
            return
        }
        guard permissionTimer == nil else { return }
        permissionTimer = .scheduledTimer(
            timeInterval: 2, target: self, selector: #selector(checkPermission), userInfo: nil, repeats: true)
        permissionTimer?.tolerance = 1
    }

    @objc private func checkPermission() {
        if AXIsProcessTrusted() { refresh() }
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        switch state {
        case .active, .off:
            add("Standard scrolling for mice", #selector(toggleScrolling), to: menu, checked: state == .active)
        case .needsPermission:
            add("Allow scrolling control…", #selector(openPermissionSettings), to: menu)
        case .needsNaturalScrolling:
            add("Turn on Natural scrolling to use Danger Mouse…", #selector(openTrackpadSettings), to: menu)
        }
        add("No trackpad acceleration", #selector(toggleTrackpad), to: menu, checked: defaults.bool(forKey: Self.noAccelerationKey))
        let acceleration = AppleSettings.mouseAccelerationIsOff ? "off" : "on"
        add("Mouse acceleration: \(acceleration) in System Settings", #selector(openMouseSettings), to: menu)
        menu.addItem(.separator())
        add("Start at login", #selector(toggleLogin), to: menu, checked: SMAppService.mainApp.status == .enabled)
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    private func add(_ title: String, _ action: Selector, to menu: NSMenu, checked: Bool = false) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = checked ? .on : .off
    }

    @objc private func toggleScrolling() {
        defaults.set(!defaults.bool(forKey: Self.wantedKey), forKey: Self.wantedKey)
        refresh()
    }

    @objc private func toggleTrackpad() {
        let off = !defaults.bool(forKey: Self.noAccelerationKey)
        defaults.set(off, forKey: Self.noAccelerationKey)
        Trackpad.setAcceleration(off ? TrackpadAcceleration.off : TrackpadAcceleration.value(forTrackingSpeed: AppleSettings.trackingSpeed))
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc private func openPermissionSettings() { openSettings("settings.PrivacySecurity.extension?Privacy_Accessibility") }
    @objc private func openTrackpadSettings() { openSettings("Trackpad-Settings.extension") }
    @objc private func openMouseSettings() { openSettings("Mouse-Settings.extension") }

    private func openSettings(_ page: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.\(page)") { NSWorkspace.shared.open(url) }
    }
}
