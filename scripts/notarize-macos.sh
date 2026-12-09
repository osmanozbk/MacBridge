#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
app=${MACBRIDGE_APP_PATH:-"$root/build/macos.noindex/MacBridge.app"}
profile=${1:?Usage: sh scripts/notarize-macos.sh KEYCHAIN_PROFILE}
signature=$(/usr/bin/codesign -dvv "$app" 2>&1)
case "$signature" in
    *"Authority=Developer ID Application:"*) ;;
    *) printf '%s\n' 'A Developer ID Application signature is required; nothing was uploaded.' >&2; exit 1 ;;
esac
/usr/bin/codesign --verify --deep --strict "$app"
temporary=$(mktemp -d "$root/build/notarize.XXXXXX")
trap 'rm -rf "$temporary"' EXIT HUP INT TERM
/usr/bin/ditto -c -k --keepParent "$app" "$temporary/MacBridge.zip"
xcrun notarytool submit "$temporary/MacBridge.zip" --keychain-profile "$profile" --wait
xcrun stapler staple "$app"
xcrun stapler validate "$app"
python3 "$root/scripts/package-macos.py" --notarized-app
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
arch=$(/usr/bin/lipo -archs "$app/Contents/MacOS/MacBridge" | tr ' ' '-')
disk="$root/build/distribution/MacBridge-$version-macOS-$arch.dmg"
signing_identity=$(printf '%s\n' "$signature" | /usr/bin/awk '/^Authority=Developer ID Application:/ { sub(/^Authority=/, ""); print; exit }')
/usr/bin/codesign --force --sign "$signing_identity" --timestamp "$disk"
xcrun notarytool submit "$disk" --keychain-profile "$profile" --wait
xcrun stapler staple "$disk"
xcrun stapler validate "$disk"
python3 - "$disk" <<'PY'
from pathlib import Path
import hashlib, json, sys
disk = Path(sys.argv[1])
manifest = disk.with_suffix('.json')
data = json.loads(manifest.read_text())
data['notarized'] = True
data['files'][disk.name] = {'bytes': disk.stat().st_size, 'sha256': hashlib.sha256(disk.read_bytes()).hexdigest()}
manifest.write_text(json.dumps(data, indent=2) + '\n')
PY
