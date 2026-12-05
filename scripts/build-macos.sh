#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
package_path="$project_root/macOS"
cmake_path=$(command -v cmake || true)
if [ -z "$cmake_path" ]; then
    cmake_path="$project_root/build/pairing-tools/cmake/data/bin/cmake"
fi
if [ ! -x "$cmake_path" ]; then
    printf '%s\n' 'CMake 3.25+ is required. Development setup: python3 -m pip install --target build/pairing-tools cmake==4.1.2' >&2
    exit 1
fi
"$cmake_path" -S "$project_root/pairing" -B "$project_root/build/pairing-native" -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0
"$cmake_path" --build "$project_root/build/pairing-native" --target MacBridge.Pairing --parallel 4
swift build --package-path "$package_path" --configuration release
binary_path=$(swift build --package-path "$package_path" --configuration release --show-bin-path)
app_path=${MACBRIDGE_APP_PATH:-"$project_root/build/macos.noindex/MacBridge.app"}
mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Frameworks" "$app_path/Contents/Resources"
cp "$project_root/build/pairing-native/libMacBridge.Pairing.dylib" "$app_path/Contents/Frameworks/"
cp "$project_root/build/pairing-native/ThirdPartyNotices.txt" "$app_path/Contents/Resources/"
cp "$project_root/LICENSE" "$app_path/Contents/Resources/LICENSE.txt"
cp "$binary_path/MacBridge" "$app_path/Contents/MacOS/MacBridge"
cp "$package_path/Resources/AppIcon.icns" "$app_path/Contents/Resources/"
cp "$package_path/Resources/Info.plist" "$app_path/Contents/Info.plist"
cp -R "$package_path/Resources/en.lproj" "$package_path/Resources/tr.lproj" "$app_path/Contents/Resources/"
signing_identity=${MACBRIDGE_SIGNING_IDENTITY:-}
if [ -z "$signing_identity" ]; then
    signing_identity=$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/awk '/"Apple Development:/ {print $2; exit}')
fi
if [ -z "$signing_identity" ]; then
    signing_identity=-
    printf '%s\n' 'No Apple Development identity found; using ad-hoc signing. Screen recording permission may need renewal.' >&2
fi
signing_name=$signing_identity
if [ "$signing_identity" != - ]; then
    identities=$(/usr/bin/security find-identity -v -p codesigning)
    resolved_identity=$(printf '%s\n' "$identities" | /usr/bin/awk -v identity="$signing_identity" '
        $2 == identity || index($0, "\"" identity "\"") { print $2; exit }
    ')
    if [ -z "$resolved_identity" ]; then
        printf '%s\n' 'Requested signing identity was not found.' >&2
        exit 1
    fi
    signing_name=$(printf '%s\n' "$identities" | /usr/bin/awk -v identity="$resolved_identity" '
        $2 == identity { sub(/^[^"]*"/, ""); sub(/".*$/, ""); print; exit }
    ')
    signing_identity=$resolved_identity
fi
case "$signing_name" in
    "Developer ID Application:"*) set -- --options runtime --timestamp ;;
    *) set -- --timestamp=none ;;
esac
/usr/bin/codesign --force --sign "$signing_identity" "$@" "$app_path/Contents/Frameworks/libMacBridge.Pairing.dylib"
/usr/bin/codesign --force --sign "$signing_identity" "$@" "$app_path"
printf '%s\n' "$app_path"
