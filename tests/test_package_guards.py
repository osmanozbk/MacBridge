"""Packaging guards remain effective with Python optimizations enabled."""
from pathlib import Path
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent


class PackageGuardChecks(unittest.TestCase):
    def check_rejected(self, identifier, entitlements, expected):
        with tempfile.TemporaryDirectory(prefix='MacBridge-package-guard-') as directory:
            root = Path(directory)
            script = root / 'scripts/package-macos.py'
            script.parent.mkdir()
            shutil.copy2(ROOT / 'scripts/package-macos.py', script)
            contents = root / 'build/macos.noindex/MacBridge.app/Contents'
            contents.mkdir(parents=True)
            (contents / 'Info.plist').write_bytes(plistlib.dumps({'CFBundleIdentifier': identifier}))

            # Run the real script under -O; mock OS tools so rejection has no side effects.
            harness = '''
import plistlib, runpy, subprocess, sys
from unittest.mock import patch
def codesign(command, **kwargs):
    if command[0] != 'codesign':
        raise RuntimeError('Packaging continued past the guard')
    return subprocess.CompletedProcess(command, 0, stdout=plistlib.dumps(ENTITLEMENTS))
with patch('subprocess.run', side_effect=codesign):
    script_path = sys.argv.pop(1)
    runpy.run_path(script_path, run_name='__main__')
'''.replace('ENTITLEMENTS', repr(entitlements))
            result = subprocess.run([sys.executable, '-O', '-c', harness, str(script)],
                                    capture_output=True, text=True, timeout=10,
                                    env={**os.environ, 'MACBRIDGE_APP_PATH': str(contents.parent)})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(expected, result.stderr)
            self.assertFalse((root / 'build/distribution').exists())

    def test_rejects_foreign_bundle_with_optimization(self):
        self.check_rejected('example.other', {}, 'The source is not a MacBridge app')

    def test_rejects_debuggable_bundle_with_optimization(self):
        self.check_rejected('local.macbridge.sender', {'com.apple.security.get-task-allow': True},
                            'The profiling copy cannot be packaged')

    def test_rejects_missing_language_resources(self):
        self.check_rejected('local.macbridge.sender', {}, 'Missing language resource')

    def test_rejects_missing_notary_ticket_before_packaging(self):
        with tempfile.TemporaryDirectory(prefix='MacBridge-notary-guard-') as directory:
            root = Path(directory)
            script = root / 'scripts/package-macos.py'
            script.parent.mkdir()
            shutil.copy2(ROOT / 'scripts/package-macos.py', script)
            contents = root / 'build/macos.noindex/MacBridge.app/Contents'
            contents.mkdir(parents=True)
            (contents / 'Info.plist').write_bytes(plistlib.dumps({'CFBundleIdentifier': 'local.macbridge.sender'}))
            harness = '''
import runpy, subprocess, sys
from unittest.mock import patch
def run(command, **kwargs):
    if command[:3] == ['xcrun', 'stapler', 'validate']:
        raise subprocess.CalledProcessError(65, command)
    if command[0] != 'codesign':
        raise RuntimeError('Packaging continued without a valid ticket')
    return subprocess.CompletedProcess(command, 0)
script_path = sys.argv.pop(1)
with patch('subprocess.run', side_effect=run):
    runpy.run_path(script_path, run_name='__main__')
'''
            result = subprocess.run([sys.executable, '-O', '-c', harness, str(script), '--notarized-app'],
                                    capture_output=True, text=True, timeout=10,
                                    env={**os.environ, 'MACBRIDGE_APP_PATH': str(contents.parent)})
            self.assertNotEqual(result.returncode, 0)
            self.assertIn('exit status 65', result.stderr)
            self.assertFalse((root / 'build/distribution').exists())


if __name__ == '__main__':
    unittest.main()
