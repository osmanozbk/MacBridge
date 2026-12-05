#!/usr/bin/env python3
"""Package the existing signed build; no upload, notarization or security-setting changes."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import plistlib
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--notarized-app', action='store_true', help='Require a valid stapled app ticket before packaging.')
options = parser.parse_args()
root = Path(__file__).resolve().parent.parent
app = Path(os.environ.get('MACBRIDGE_APP_PATH', root / 'build/macos.noindex/MacBridge.app'))
info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
if info.get('CFBundleIdentifier') != 'local.macbridge.sender':
    raise SystemExit('The source is not a MacBridge app.')
subprocess.run(['codesign', '--verify', '--deep', '--strict', str(app)], check=True)
if options.notarized_app:
    subprocess.run(['xcrun', 'stapler', 'validate', str(app)], check=True)
entitlements = subprocess.run(['codesign', '-d', '--entitlements', ':-', str(app)], check=True, capture_output=True).stdout
if (plistlib.loads(entitlements) if entitlements.strip() else {}).get('com.apple.security.get-task-allow'):
    raise SystemExit('The profiling copy cannot be packaged.')
for language in ('en', 'tr'):
    for table in ('Localizable.strings', 'InfoPlist.strings'):
        if not (app / 'Contents/Resources' / (language + '.lproj') / table).is_file():
            raise SystemExit(f'Missing language resource: {language}/{table}')
architectures = subprocess.check_output(['lipo', '-archs', str(app / 'Contents/MacOS/MacBridge')], text=True).strip().replace(' ', '-')
version = info['CFBundleShortVersionString']
output = root / 'build/distribution'
output.mkdir(parents=True, exist_ok=True)
name = f'MacBridge-{version}-macOS-{architectures}'
archive, disk = output / (name + '.zip'), output / (name + '.dmg')
for path in (archive, disk):
    if path.exists():
        path.unlink()  # Only these reproducible generated artifacts.
subprocess.run(['ditto', '-c', '-k', '--sequesterRsrc', '--keepParent', str(app), str(archive)], check=True)
with tempfile.TemporaryDirectory(prefix='MacBridge-package-', dir=root / 'build') as temporary:
    stage = Path(temporary)
    shutil.copytree(app, stage / 'MacBridge.app', symlinks=True)
    (stage / 'Applications').symlink_to('/Applications', target_is_directory=True)
    distribution_note = (
        'The app is Developer ID signed and notarized by Apple.\n'
        if options.notarized_app else
        'This is a local development/preview package, not a notarized distribution.\n'
    )
    (stage / 'Installation.txt').write_text(
        'MacBridge\n\nDrag MacBridge to Applications.\n'
        'For a per-user installation without administrator access, place the app from the ZIP in ~/Applications.\n'
        'Quit MacBridge from its menu before updating.\n'
        'Grant screen recording and local network permissions through macOS.\n\n'
        + distribution_note +
        'Gatekeeper acceptance on another clean Mac has not been verified.\n', encoding='utf-8')
    modern = subprocess.run(['diskutil', 'image', 'create', 'from', '--help'], capture_output=True).returncode == 0
    command = (['diskutil', 'image', 'create', 'from', '--volumeName', 'MacBridge', '--format', 'UDZO', str(stage), str(disk)]
               if modern else ['hdiutil', 'create', '-volname', 'MacBridge', '-srcfolder', str(stage), '-format', 'UDZO', str(disk)])
    subprocess.run(command, check=True)
files = {p.name: {'bytes': p.stat().st_size, 'sha256': hashlib.sha256(p.read_bytes()).hexdigest()} for p in (archive, disk)}
(output / (name + '.json')).write_text(json.dumps({'version': version, 'build': info['CFBundleVersion'], 'architectures': architectures, 'notarized': False, 'files': files}, indent=2) + '\n')
for path in (disk, archive):
    print(path)
