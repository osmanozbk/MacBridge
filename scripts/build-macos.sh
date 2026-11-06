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
signing_identity=${MACBRIDGE_SIGNING_IDENTITY:-}
if [ -z "$signing_identity" ]; then
    signing_identity=$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/awk '/"Apple Development:/ {print $2; exit}')
fi
if [ -z "$signing_identity" ]; then
    signing_identity=-
    printf '%s\n' 'No Apple Development identity found; using ad-hoc signing. Screen recording permission may need renewal.' >&2
fi
/usr/bin/codesign --force --sign "$signing_identity" --timestamp=none "$app_path"
printf '%s\n' "$app_path"
