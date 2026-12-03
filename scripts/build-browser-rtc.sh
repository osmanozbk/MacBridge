#!/bin/sh
set -eu
project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cmake_path=$(command -v cmake || true)
if [ -z "$cmake_path" ]; then cmake_path="$project_root/build/pairing-tools/cmake/data/bin/cmake"; fi
rtc_source="$project_root/build/browser-rtc-source"
rtc_commit=af4d275e6a61ba3da7ed83dec8d2edb63f51a2bc
if [ ! -d "$rtc_source/.git" ]; then
  git clone --branch v0.25.0 --depth 1 --recurse-submodules --shallow-submodules https://github.com/paullouisageneau/libdatachannel.git "$rtc_source"
fi
if [ "$(git -C "$rtc_source" rev-parse HEAD)" != "$rtc_commit" ]; then
  printf '%s\n' 'WebRTC source revision mismatch.' >&2; exit 1
fi
if git -C "$rtc_source" submodule status --recursive | /usr/bin/awk '/^[+-U]/ { found=1 } END { exit !found }'; then
  printf '%s\n' 'WebRTC submodules must match the pinned parent revision.' >&2; exit 1
fi
openssl_root=${MACBRIDGE_OPENSSL_ROOT:-/opt/homebrew/opt/openssl@3}
if [ ! -f "$openssl_root/lib/libssl.a" ] || [ ! -f "$openssl_root/lib/libcrypto.a" ]; then
  printf '%s\n' 'Browser developer build requires static OpenSSL 3 (MACBRIDGE_OPENSSL_ROOT). The app does not require a runtime installation.' >&2; exit 1
fi
"$cmake_path" -S "$project_root/browser-rtc" -B "$project_root/build/browser-rtc-native" -DRTC_SOURCE="$rtc_source" -DOPENSSL_ROOT_DIR="$openssl_root" -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0
"$cmake_path" --build "$project_root/build/browser-rtc-native" --target MacBridge.BrowserRTC --parallel 4
python3 "$project_root/scripts/browser-rtc-notices.py" "$openssl_root"
