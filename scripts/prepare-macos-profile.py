#!/usr/bin/env python3
"""Create a local, debuggable copy of the signed Release app. Never distribute it."""
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile


def run(*args):
    return subprocess.run(args, check=True, capture_output=True)


def main():
    root = Path(__file__).resolve().parent.parent
    source = root / "build/macos.noindex/MacBridge.app"
    destination = root / "build/macos.noindex/MacBridge-Profile.app"
    run("codesign", "--verify", "--deep", "--strict", str(source))
    signature = run("codesign", "-dvv", str(source)).stderr.decode()
    authority = re.search(r"^Authority=(Apple Development:.+)$", signature, re.MULTILINE)
    if not authority:
        raise SystemExit("Build the Release app with an Apple Development identity first.")
    identities = run("security", "find-identity", "-v", "-p", "codesigning").stdout.decode()
    identity = next((match.group(1) for match in re.finditer(r'([0-9A-F]{40}) "([^"]+)"', identities)
                     if match.group(2) == authority.group(1)), None)
    if not identity:
        raise SystemExit("The Release app's signing identity is unavailable.")
    raw = run("codesign", "-d", "--entitlements", ":-", str(source)).stdout
    entitlements = plistlib.loads(raw) if raw.strip() else {}
    if entitlements.get("com.apple.security.get-task-allow"):
        raise SystemExit("The normal app must not have get-task-allow.")
    entitlements["com.apple.security.get-task-allow"] = True
    # Preserve the existing identifier and signer for capture permission continuity.
    if destination.exists():
        shutil.rmtree(destination)
    shutil.copytree(source, destination, symlinks=True)
    with tempfile.TemporaryDirectory(prefix="macbridge-sign-") as temporary:
        path = Path(temporary) / "profile.plist"
        path.write_bytes(plistlib.dumps(entitlements))
        run("codesign", "--force", "--sign", identity, "--entitlements", str(path),
            "--timestamp=none", str(destination))
    run("codesign", "--verify", "--deep", "--strict", str(destination))
    if run("codesign", "-dvv", str(source)).stderr.decode() != signature:
        raise SystemExit("The normal app signature unexpectedly changed.")
    print(destination)
    print("Local profiling only. Remove this copy after use; never publish it.")


if __name__ == "__main__":
    main()
