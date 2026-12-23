#!/bin/bash
# Makes build/Danger Mouse.zip, which holds the app and its test tools.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/make-app.sh

compile
bin="$(compile --show-bin-path)"

# Assembled in a temporary folder because iCloud adds labels to apps in synced folders, which breaks their signature.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
out="$tmp/Danger Mouse"
make_danger_mouse "$bin" "$out/Danger Mouse.app"
make_app "$bin/motion-probe" Resources/SmoothnessTest-Info.plist "$out/Smoothness Test.app"
cp scripts/check-mice.sh README.md SECURITY.md "$out/"

mkdir -p build
rm -f "build/Danger Mouse.zip"
ditto -c -k --norsrc --noextattr --keepParent "$out" "build/Danger Mouse.zip"
echo "Built build/Danger Mouse.zip"
echo "Code hash: $(code_hash "$out/Danger Mouse.app")"
