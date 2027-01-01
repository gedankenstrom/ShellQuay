#!/bin/zsh
set -e

APP="$(cd "$(dirname "$0")" && pwd)/build/Server Login.app"
MODULE_CACHE="${TMPDIR:-/tmp}/server-login-module-cache"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
mkdir -p "$MODULE_CACHE"
cp "$(dirname "$0")/Info.plist" "$APP/Contents/Info.plist"
cp "$(dirname "$0")/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
rm -f "$APP/Contents/Resources/TerminalNewTabDefault.scpt"
printf 'APPL????' > "$APP/Contents/PkgInfo"
swiftc -target "$(uname -m)-apple-macosx13.0" -parse-as-library -module-cache-path "$MODULE_CACHE" -O "$(dirname "$0")/MacServerMenu.swift" -o "$APP/Contents/MacOS/ServerLogin" -framework SwiftUI -framework AppKit
printf 'Built %s\n' "$APP"
