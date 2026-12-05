#!/usr/bin/env python3
"""Install the local signed build for the current user; never changes privacy settings."""
import argparse
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--source', type=Path, default=root / 'build/macos.noindex/MacBridge.app')
parser.add_argument('--destination', type=Path, default=Path.home() / 'Applications/MacBridge.app')
args = parser.parse_args()
source, destination = args.source.resolve(), args.destination.expanduser().resolve()
if source == destination or source in destination.parents or destination in source.parents:
    parser.error('Source and destination must be separate app folders.')
info = plistlib.loads((source / 'Contents/Info.plist').read_bytes())
if info.get('CFBundleIdentifier') != 'local.macbridge.sender':
    parser.error('The source is not a MacBridge app.')
if subprocess.run(['pgrep', '-x', 'MacBridge'], capture_output=True).returncode == 0:
    parser.exit(1, 'Quit MacBridge from its menu first; the running app was not updated.\n')
subprocess.run(['codesign', '--verify', '--deep', '--strict', str(source)], check=True)
raw_entitlements = subprocess.run(['codesign', '-d', '--entitlements', ':-', str(source)], check=True, capture_output=True).stdout
if (plistlib.loads(raw_entitlements) if raw_entitlements.strip() else {}).get('com.apple.security.get-task-allow'):
    parser.error('The profiling app cannot be installed; choose the normal Release build.')
if destination.exists():
    existing = plistlib.loads((destination / 'Contents/Info.plist').read_bytes())
    if existing.get('CFBundleIdentifier') != info['CFBundleIdentifier']:
        parser.error('The destination contains another application; it was not overwritten.')
destination.parent.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(prefix='.MacBridge-install-', dir=destination.parent) as temporary:
    temporary = Path(temporary)
    staged, previous = temporary / 'MacBridge.app', temporary / 'previous.app'
    shutil.copytree(source, staged, symlinks=True)
    subprocess.run(['codesign', '--verify', '--deep', '--strict', str(staged)], check=True)
    if destination.exists():
        destination.rename(previous)
    installed = False
    try:
        staged.rename(destination)
        installed = True
        subprocess.run(['codesign', '--verify', '--deep', '--strict', str(destination)], check=True)
    except BaseException:
        if installed and destination.exists():
            shutil.rmtree(destination)
        if previous.exists():
            previous.rename(destination)
        raise
print(f'Installed: {destination} · {info["CFBundleShortVersionString"]}')
register = '/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister'
if destination == (Path.home() / 'Applications/MacBridge.app').resolve():
    legacy = root / 'build/MacBridge.app'
    if legacy != source and legacy.is_dir() and not legacy.is_symlink():
        legacy_info = plistlib.loads((legacy / 'Contents/Info.plist').read_bytes())
        if legacy_info.get('CFBundleIdentifier') == info['CFBundleIdentifier']:
            subprocess.run([register, '-u', str(legacy)], check=False, capture_output=True)
            shutil.rmtree(legacy)
    subprocess.run([register, '-u', str(source)], check=False, capture_output=True)
    subprocess.run([register, '-f', str(destination)], check=True, capture_output=True)
print('Open the app from Finder. Permissions and pairing records were not changed.')
