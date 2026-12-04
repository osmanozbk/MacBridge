"""Packaging guards remain effective with Python optimizations enabled."""
from pathlib import Path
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
    runpy.run_path(sys.argv[1], run_name='__main__')
'''.replace('ENTITLEMENTS', repr(entitlements))
            result = subprocess.run([sys.executable, '-O', '-c', harness, str(script)],
                                    capture_output=True, text=True, timeout=10)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn(expected, result.stderr)
            self.assertFalse((root / 'build/distribution').exists())

    def test_rejects_foreign_bundle_with_optimization(self):
        self.check_rejected('example.other', {}, 'Kaynak MacBridge uygulaması değil')

    def test_rejects_debuggable_bundle_with_optimization(self):
        self.check_rejected('local.macbridge.sender', {'com.apple.security.get-task-allow': True},
                            'Profil kopyası paketlenemez')


if __name__ == '__main__':
    unittest.main()
