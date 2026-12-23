#!/bin/bash
# Runs the tests. Command Line Tools without Xcode need to be told where the test plugin is.
set -euo pipefail
cd "$(dirname "$0")/.."
plugins="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
flags=()
[ -d "$plugins" ] && flags=(-Xswiftc -plugin-path -Xswiftc "$plugins")
exec swift test ${flags[@]+"${flags[@]}"} "$@"
