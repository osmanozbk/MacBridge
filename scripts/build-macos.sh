#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
package_path="$project_root/macOS"
swift build --package-path "$package_path" --configuration release
binary_path=$(swift build --package-path "$package_path" --configuration release --show-bin-path)
app_path="$project_root/build/MacBridge.app"
mkdir -p "$app_path/Contents/MacOS"
cp "$binary_path/MacBridge" "$app_path/Contents/MacOS/MacBridge"
cp "$package_path/Resources/Info.plist" "$app_path/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$app_path"
printf '%s\n' "$app_path"
