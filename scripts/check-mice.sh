#!/bin/bash
# Shows whether macOS is really applying "no acceleration" to each mouse and trackpad. Changes nothing.
set -euo pipefail
hidutil dump services 2>/dev/null | /usr/bin/python3 -I -c '
import plistlib, subprocess, sys

raw = sys.stdin.buffer.read()
records = plistlib.loads(raw[raw.find(b"<?xml"):])["ServiceRecords"]
listing = subprocess.run(["/usr/bin/hidutil", "property", "--get", "Product"], capture_output=True, text=True).stdout
names = {p[0]: p[2].strip() for p in (l.split(None, 2) for l in listing.splitlines()) if len(p) == 3 and p[1] == "Product"}

found = False
for r in records:
    kind = {(1, 2): "Mouse", (13, 12): "Trackpad"}.get((r.get("PrimaryUsagePage"), r.get("PrimaryUsage")))
    if kind is None or r.get("Transport") == "UniversalControl":
        continue
    plugins = [f.get("plugin") for f in r.get("ServiceFilterDebug", []) if isinstance(f, dict)]
    live = next((p["Property"] for p in plugins if isinstance(p, dict) and "Property" in p), None)
    if live is None:
        continue
    found = True
    name = names.get(format(r["IORegistryEntryID"], "x"), kind)
    if "IOClass" not in r:
        result = "shared from another Mac, which controls its acceleration. Run this there."
    elif live.get(f"HID{kind}Acceleration", 0) < 0 or (kind == "Mouse" and live.get("HIDUseLinearScalingMouseAcceleration")):
        result = "acceleration is OFF"
    else:
        result = "acceleration is ON"
    print(f"{name}: {result}")
if not found:
    print("No mouse or trackpad found.")
'
