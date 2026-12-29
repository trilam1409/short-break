#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Short Break.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
swiftc -module-cache-path build/cache -target "$(uname -m)-apple-macos13.0" main.swift -o "$app/Contents/MacOS/ShortBreak"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
