# Security

## What you are trusting

Danger Mouse needs the permission macOS calls **Device Control and Data Access** (**Accessibility** before macOS 27). That permission is broad: an app holding it could read typing, click and type for you. macOS has no "scrolling only" version, so the protection is that the app is small and you can check what it does.

## What it does

- Asks macOS for scroll events only. It never receives typing, clicks or mouse movement.
- Changes the direction of mouse wheel events and passes them on. Nothing is recorded.
- Turns off trackpad acceleration by changing one setting on the trackpad, `HIDTrackpadAcceleration`. It skips mice, and it disconnects straight after.
- Asks macOS to say when a trackpad is connected or reset, so it can set that again.
- Reads three Apple settings: Natural scrolling, Pointer acceleration and the trackpad's Tracking speed. It never changes them.
- Saves three settings of its own: whether each of its two features is on, and whether it has been opened before.
- Adds itself to login items the first time it's opened from Applications. The menu can turn that off.

It has no networking, no updater and no third-party code.

It uses one function Apple doesn't document, `IOHIDEventSystemClientCreate`. The documented version isn't allowed to change trackpad acceleration. The same connection could be used to listen to input, so the audit fails if the app contains any function that does that. A macOS update could stop this feature working, but scrolling doesn't depend on it.

## What protects it from other programs

- The permission is tied to this exact build. A modified copy doesn't inherit it.
- Apple's hardened runtime is on and there are no exceptions to it, so other programs can't load code into it.
- It takes no commands from other programs. The most one could do is quit it or flip its on/off settings.
- If macOS switches the filter off or takes the permission away, the app removes its filter so that scrolling isn't blocked.

## Check it yourself

`scripts/audit.sh` rebuilds the app from source and confirms it matches the shipped one, then checks its libraries, functions, signature and protections against reviewed lists. If the app is running, it also asks macOS which events that copy receives. A check it can't make is reported as incomplete, never as a pass.

## Review history

**December 2026, version 1.0.** Reviewed by Claude, which also wrote the app, using a separate reviewer that hadn't seen the reasoning behind it. This is not an independent professional audit.

- No high or medium severity vulnerabilities found.
- The first version of `audit.sh` could have passed an app that listened to more than scrolling, missed some ways of using the network, and passed when its own tools failed. It was rewritten, and it now fails on test copies altered in those ways.
- `--check` could hide slow moments by resetting the worst-case time before reading it. Fixed.
- Four extra scroll values weren't being reversed. Fixed.

**December 2026, version 1.1.** Added trackpad acceleration and the logo. Checked by Claude, which also wrote it, without a separate reviewer.

- `audit.sh` used to ban every device function. It now allows only the ones needed to change this setting, and fails on anything else.
- It was tested on four altered copies: two that listened to devices, one that changed mouse acceleration, and one that didn't skip mice. It failed all four.

## Known limits

- The app isn't notarized by Apple, so macOS can't vouch for who made it. Only install a copy you built or got directly from someone you trust.
- It can't use Apple's App Sandbox, which doesn't allow changing scroll events.
