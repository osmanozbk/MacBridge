"""Opt-in checks against a real signed bundle; no launch, privacy or system changes."""
import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent
SOURCE = Path(os.environ.get('MACBRIDGE_APP_PATH', ROOT / 'build/macos.noindex/MacBridge.app'))

@unittest.skipUnless(sys.platform == 'darwin' and os.environ.get('MACBRIDGE_INSTALL_TEST') == '1', 'Requires macOS and explicit install checks')
class InstallChecks(unittest.TestCase):
    def install(self, target):
        return subprocess.run([sys.executable, str(ROOT / 'scripts/install-macos.py'), '--source', str(SOURCE), '--destination', str(target)], capture_output=True, text=True)

    def test_install_and_replace_same_bundle(self):
        with tempfile.TemporaryDirectory(prefix='MacBridge-install-check-') as directory:
            target = Path(directory) / 'MacBridge.app'
            for _ in range(2):
                result = self.install(target)
                self.assertEqual(result.returncode, 0, result.stderr)
                actual = plistlib.loads((target / 'Contents/Info.plist').read_bytes())
                expected = plistlib.loads((SOURCE / 'Contents/Info.plist').read_bytes())
                self.assertEqual(actual, expected)
                self.assertTrue((target / 'Contents/Resources/AppIcon.icns').exists())
                subprocess.run(['codesign', '--verify', '--deep', '--strict', str(target)], check=True)
            self.assertEqual(list(Path(directory).iterdir()), [target])

    def test_foreign_bundle_is_preserved(self):
        with tempfile.TemporaryDirectory(prefix='MacBridge-foreign-check-') as directory:
            target = Path(directory) / 'Other.app'
            (target / 'Contents').mkdir(parents=True)
            path = target / 'Contents/Info.plist'
            original = plistlib.dumps({'CFBundleIdentifier': 'example.other'})
            path.write_bytes(original)
            result = self.install(target)
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(path.read_bytes(), original)
            self.assertIn('another application', result.stderr)

if __name__ == '__main__':
    unittest.main()
