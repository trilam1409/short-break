#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Short Break.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources"
cp ShortBreak.icns "$app/Contents/Resources/"
swiftc -module-cache-path build/cache -target "$(uname -m)-apple-macos13.0" main.swift -o "$app/Contents/MacOS/ShortBreak"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
