# Shared by build.sh and audit.sh, so the audit can rebuild exactly what was shipped.

# make_app <executable> <Info.plist> <app to create> [pictures...]
make_app() {
  mkdir -p "$3/Contents/MacOS"
  cp "$1" "$3/Contents/MacOS/"
  cp "$2" "$3/Contents/Info.plist"
  if [ $# -gt 3 ]; then mkdir -p "$3/Contents/Resources"; cp "${@:4}" "$3/Contents/Resources/"; fi
  xattr -cr "$3"
  codesign --force --options runtime --sign - "$3" 2>/dev/null
  codesign --verify --strict "$3"
}

# make_danger_mouse <folder with the executable> <app to create>
make_danger_mouse() { make_app "$1/DangerMouse" Resources/Info.plist "$2" Resources/AppIcon.icns Resources/MenuIcon.png; }

compile() { swift build -c release --arch arm64 "$@"; }

# The code hash macOS ties the permission to. Takes an app, or +PID for a running process.
code_hash() { codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p'; }
