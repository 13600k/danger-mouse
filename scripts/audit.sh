#!/bin/bash
# Security audit of the built app. Audits build/Danger Mouse.zip, or the app given as an argument.
#
#   exit 0  everything passed, including the check of the running app
#   exit 1  something failed
#   exit 3  incomplete: nothing failed, but the app wasn't running so its live filter couldn't be checked
#
# --update-lists rewrites the reviewed lists from the built app. Read the diff before accepting it.
set -uo pipefail
cd "$(dirname "$0")/.."
. scripts/make-app.sh
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
failed=0
stop() { echo "CANNOT AUDIT: $1"; exit 1; }
check() { # description, problems found (empty means pass)
  if [ -z "$2" ]; then echo "PASS  $1"; else echo "FAIL  $1"; echo "$2" | head -20 | sed 's/^/        /'; failed=1; fi
}

app="${1:-}"
if [ -z "$app" ] || [ "$app" = "--update-lists" ]; then
  ditto -x -k "build/Danger Mouse.zip" "$tmp/zip" 2>/dev/null || stop "no build found. Run scripts/build.sh first."
  app="$tmp/zip/Danger Mouse/Danger Mouse.app"
fi
bin="$app/Contents/MacOS/DangerMouse"
[ -f "$bin" ] || stop "no app at $app"

# An inspection tool that fails prints nothing, which must never look like "nothing suspicious".
nm -u "$bin" 2>/dev/null | sed 's/^ *//' | LC_ALL=C sort -u > "$tmp/imports"
otool -v -s __TEXT __objc_methname "$bin" 2>/dev/null | tail -n +3 | sed 's/^[0-9a-f]*  *//' | LC_ALL=C sort -u > "$tmp/methods"
otool -L "$bin" 2>/dev/null | tail -n +2 | awk '{print $1}' > "$tmp/libraries"
hash="$(code_hash "$app")"
for part in imports methods libraries; do [ -s "$tmp/$part" ] || stop "could not read the app's $part"; done
[ -n "$hash" ] || stop "could not read the app's code hash"

if [ "${1:-}" = "--update-lists" ]; then
  cp "$tmp/imports" scripts/allowed-imports.txt
  cp "$tmp/methods" scripts/allowed-methods.txt
  echo "Lists updated. Review them with: git diff scripts/"
  exit
fi
echo "Auditing code hash $hash"

# --- Is this app really built from this source?
compile > "$tmp/build.log" 2>&1 || stop "the source doesn't build"
make_danger_mouse "$(compile --show-bin-path)" "$tmp/fresh.app" || stop "could not rebuild the app"
check "App matches the source in this folder" "$([ "$(code_hash "$tmp/fresh.app")" = "$hash" ] || echo 'different code: run scripts/build.sh and audit again')"
check "Tests pass, including the one that fixes the event mask to scrolling" "$(scripts/test.sh > "$tmp/test.log" 2>&1 || grep -E '✘|error:' "$tmp/test.log" || { [ -s "$tmp/test.log" ] && tail -3 "$tmp/test.log" | grep -v passed; })"

# --- What can it do?
check "No third-party packages" "$(grep -nE '\.package\(|unsafeFlags|binaryTarget|\.plugin\(' Package.swift; ls Package.resolved 2>/dev/null)"
check "Links only Apple's system libraries" "$(grep -vE '^(/System/Library/Frameworks/|/usr/lib/)' "$tmp/libraries")"
check "Every system function it uses has been reviewed" "$(LC_ALL=C comm -23 "$tmp/imports" scripts/allowed-imports.txt)"
check "Every system method it uses has been reviewed" "$(LC_ALL=C comm -23 "$tmp/methods" scripts/allowed-methods.txt)"
check "No networking, files, program launching or fake input" \
  "$(cat "$tmp/imports" "$tmp/methods" scripts/allowed-imports.txt scripts/allowed-methods.txt | sort -u | grep -E 'URLSession|NSURLConnection|CFNetwork|CFSocket|CFStream|7Network|_nw_|_socket$|_connect$|_getaddrinfo|contentsOf|NSFileManager|NSFileHandle|_fopen|_open$|_creat$|_unlink|NSTask|_posix_spawn|_exec[lv]|_fork$|_system$|_popen|openApplication|launchApplication|NSAppleScript|CGEventPost|CGEventCreate|CGWarp|_dlopen|_dlsym|NSPasteboard|SecItem|CGWindowList|ScreenCapture')"
check "The only address it contains is System Settings" "$(grep -rnF '://' Sources/DangerMouse Sources/DangerMouseCore; grep -rnE '"x-apple\.systempreferences:' Sources | grep -vF '"x-apple.systempreferences:com.apple.\(page)"'; strings -a "$bin" | grep -F '://')"
check "Uses one undocumented function, and it's the reviewed one" "$(grep -rnE '@_(silgen_name|extern)|dlsym|dlopen|NSClassFromString|NSSelectorFromString|objc_getClass|objc_lookUpClass|perform\(Selector' Sources/DangerMouse Sources/DangerMouseCore | grep -vxE 'Sources/DangerMouse/Trackpad\.swift:[0-9]+:@_silgen_name\("IOHIDEventSystemClientCreate"\)')"
check "Creates one event tap" "$([ "$(grep -rn 'tapCreate(' Sources/DangerMouse Sources/DangerMouseCore | wc -l | tr -d ' ')" = 1 ] || echo 'expected exactly one')"

# --- Does it stay out of the way of the mouse?
# These list devices, change a setting and say when a trackpad appears. Apple's functions for opening a device or
# receiving its input start with IO too, so they fail here. Written out here so --update-lists can't add to it.
device_functions='_IOHIDEventSystemClientCreate|_IOHIDEventSystemClientCopyServices|_IOHIDServiceClientCopyProperty|_IOHIDServiceClientSetProperty|_IOServiceMatching|_IOServiceAddMatchingNotification|_IONotificationPortCreate|_IONotificationPortSetDispatchQueue|_IOIteratorNext|_IOObjectRelease|_kIOMainPortDefault'
check "Never receives input from a device" "$(cat "$tmp/imports" "$tmp/methods" scripts/allowed-imports.txt scripts/allowed-methods.txt | sort -u | grep -E '^_k?IO|^_MT|_GC[A-Z]|addGlobalMonitor|addLocalMonitor' | grep -vxE "$device_functions")"
check "The only device setting it changes is trackpad acceleration" "$(
  strings -a "$bin" | grep -oE '\b(HID[A-Z][A-Za-z]+|UserKeyMapping)' | sort -u | grep -vx HIDTrackpadAcceleration
  grep -rn 'SetProperty(' Sources/DangerMouse Sources/DangerMouseCore | grep -vF 'IOHIDServiceClientSetProperty(device, TrackpadAcceleration.key as CFString, value as CFNumber)')"
check "It skips every device that isn't a trackpad" "$(grep -B1 'SetProperty(' Sources/DangerMouse/Trackpad.swift | grep -F 'guard TrackpadAcceleration.isTrackpad(usagePage: page, usage: usage) else { continue }' > /dev/null || echo 'the trackpad check is missing')"

# --- Is it protected from other programs?
check "Signature is valid" "$(codesign --verify --strict "$app" 2>&1)"
check "Hardened runtime is on" "$([ "$(codesign -dv "$app" 2>&1 | grep -c 'flags=.*runtime')" = 1 ] || echo 'missing')"
check "Asks for no special entitlements" "$(codesign -d --entitlements - --xml "$app" 2>/dev/null)"
check "Nothing extra inside the app" "$(cd "$app" && find . -type f | grep -vxE './Contents/(Info.plist|MacOS/DangerMouse|_CodeSignature/CodeResources|Resources/(AppIcon.icns|MenuIcon.png))')"

# --- What is the running copy really receiving? Asks macOS directly, not the app.
taps="$(/usr/bin/python3 -I - <<'PY'
import ctypes
class Tap(ctypes.Structure):
    _fields_ = [("id", ctypes.c_uint32), ("point", ctypes.c_uint32), ("options", ctypes.c_uint32), ("mask", ctypes.c_uint64),
                ("pid", ctypes.c_int32), ("target", ctypes.c_int32), ("enabled", ctypes.c_bool),
                ("least", ctypes.c_float), ("average", ctypes.c_float), ("most", ctypes.c_float)]
cg = ctypes.CDLL("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics")
taps, count = (Tap * 512)(), ctypes.c_uint32()
if cg.CGGetEventTapList(ctypes.c_uint32(512), taps, ctypes.byref(count)) == 0:
    print("ok")
    for t in taps[:count.value]:
        print(t.pid, hex(t.mask))
PY
)"
[ "${taps%%$'\n'*}" = "ok" ] || stop "macOS didn't return its list of event taps"
incomplete=1
for pid in $(pgrep -x DangerMouse); do
  check "Running copy (process $pid) is the app being audited" "$([ "$(code_hash "+$pid")" = "$hash" ] || echo 'a different build is running')"
  masks="$(echo "$taps" | awk -v pid="$pid" '$1 == pid {print $2}')"
  [ -z "$masks" ] && continue
  incomplete=0
  # 0x400000 is bit 22, Apple's number for scroll events. Written out here so the app can't influence it.
  check "Running copy receives scroll events and nothing else" "$(echo "$masks" | grep -vx 0x400000)"
done

if [ $failed = 1 ]; then echo "AUDIT FAILED"; exit 1; fi
if [ $incomplete = 1 ]; then echo "INCOMPLETE: nothing failed, but start the app and allow it to check what it really receives."; exit 3; fi
echo "AUDIT PASSED"
