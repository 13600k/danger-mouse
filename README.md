# Danger Mouse

A small Mac menu bar app that gives mice standard scrolling while the trackpad keeps natural scrolling. It also keeps trackpad acceleration off.

The only input it ever receives is scrolling. Mouse movement and clicks never reach it, so it has nothing to slow down while you play. It works the same for a mouse plugged into the Mac and for one shared from another Mac with Universal Control.

Needs macOS 14 or later on Apple silicon.

## Install

Do this on each Mac, using the same zip.

1. Unzip `Danger Mouse.zip` and drag **Danger Mouse** into Applications.
2. Open it. If macOS blocks it, go to System Settings → Privacy & Security, scroll down and click **Open Anyway**. The app isn't registered with Apple, so this happens once on a Mac that received it by download or AirDrop.
3. Allow it when asked. In Privacy & Security the page is called **Device Control and Data Access** on macOS 27 and **Accessibility** on earlier versions.
4. Keep **Natural scrolling** turned on in System Settings.

It starts at login from then on. You can turn that off in its menu.

After installing a new build, remove the old entry from that privacy page with the **–** button and allow the app again. The permission belongs to one exact build.

## Trackpad acceleration

macOS has no switch for this, so Danger Mouse turns it off. To turn it back on, untick **No trackpad acceleration** in the menu. That restores your Tracking speed.

It changes one setting on the trackpad and disconnects, so nothing runs while you move the pointer. macOS forgets the setting when it resets the trackpad, so the app sets it again when that happens, when the Mac wakes and when you open the menu.

- While acceleration is off, the trackpad's Tracking speed slider has no lasting effect. Moving it turns acceleration on until the app next sets it.
- After you quit the app, acceleration stays off until macOS next resets the trackpad.

## Mouse acceleration

Danger Mouse never changes this. Turn it off in System Settings → Mouse → Pointer acceleration. The menu shows the current setting.

"Off" means macOS applies one constant multiplier, set by the Tracking speed slider.

To see whether macOS is really applying it to your mice and trackpad, run this on the Mac they belong to:

```
bash check-mice.sh
```

## If a game stutters

Run the check:

```
"/Applications/Danger Mouse.app/Contents/MacOS/DangerMouse" --check
```

It shows what Danger Mouse receives, how long macOS says it takes per event, and which other apps sit in the path of every mouse movement.

- **Accessibility Services, "can delay movement":** this is part of macOS. A likely cause is System Settings → Accessibility → Zoom → **Use scroll gesture with modifier keys to zoom**. Turn it off and run the check again to see if it goes away.
- **Another app, "can delay movement":** quit it and try the game again.

**Smoothness Test** compares mouse movement with Danger Mouse running and not running. It takes 10 seconds each way.

## Limits

- A Magic Mouse scrolls like a trackpad, so it keeps natural scrolling.
- Use only one app that reverses scrolling. Two cancel each other out.

## Build

Needs Apple's Command Line Tools. Xcode isn't required.

```
scripts/test.sh     # run the tests
scripts/build.sh    # make build/Danger Mouse.zip
scripts/audit.sh    # check what was built
```

`swift scripts/make-icon.swift Resources` redraws the logo. It also saves a large preview, which the app doesn't use.
