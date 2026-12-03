#!/bin/sh
set -eu

project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
package_path="$project_root/macOS"
cmake_path=$(command -v cmake || true)
if [ -z "$cmake_path" ]; then
    cmake_path="$project_root/build/pairing-tools/cmake/data/bin/cmake"
fi
if [ ! -x "$cmake_path" ]; then
    printf '%s\n' 'CMake 3.25+ gerekli. Geliştirme kurulumu: python3 -m pip install --target build/pairing-tools cmake==4.1.2' >&2
    exit 1
fi
"$cmake_path" -S "$project_root/pairing" -B "$project_root/build/pairing-native" -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0
"$cmake_path" --build "$project_root/build/pairing-native" --target MacBridge.Pairing --parallel 4
swift build --package-path "$package_path" --configuration release
binary_path=$(swift build --package-path "$package_path" --configuration release --show-bin-path)
sh "$project_root/scripts/build-browser-rtc.sh"
app_path=${MACBRIDGE_APP_OUTPUT:-"$project_root/build/MacBridge.app"}
mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Frameworks" "$app_path/Contents/Resources"
cp "$project_root/build/pairing-native/libMacBridge.Pairing.dylib" "$app_path/Contents/Frameworks/"
cp "$project_root/build/browser-rtc-native/libMacBridge.BrowserRTC.dylib" "$app_path/Contents/Frameworks/"
cp "$project_root/build/browser-rtc-native/ThirdPartyNotices-BrowserRTC.txt" "$app_path/Contents/Resources/"
cp "$project_root/build/pairing-native/ThirdPartyNotices.txt" "$app_path/Contents/Resources/"
cp -R "$binary_path/MacBridge_MacBridge.bundle" "$app_path/Contents/Resources/"
cp "$binary_path/MacBridge" "$app_path/Contents/MacOS/MacBridge"
cp "$package_path/Resources/AppIcon.icns" "$app_path/Contents/Resources/"
cp "$package_path/Resources/Info.plist" "$app_path/Contents/Info.plist"
signing_identity=${MACBRIDGE_SIGNING_IDENTITY:-}
if [ -z "$signing_identity" ]; then
    signing_identity=$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/awk '/"Apple Development:/ {print $2; exit}')
fi
if [ -z "$signing_identity" ]; then
    signing_identity=-
    printf '%s\n' 'No Apple Development identity found; using ad-hoc signing. Screen recording permission may need renewal.' >&2
fi
/usr/bin/codesign --force --sign "$signing_identity" --timestamp=none "$app_path/Contents/Frameworks/libMacBridge.Pairing.dylib"
/usr/bin/codesign --force --sign "$signing_identity" --timestamp=none "$app_path/Contents/Frameworks/libMacBridge.BrowserRTC.dylib"
/usr/bin/codesign --force --sign "$signing_identity" --timestamp=none "$app_path"
printf '%s\n' "$app_path"
