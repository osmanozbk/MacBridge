#!/usr/bin/env python3
"""Check the signed Mac probe against a temporary loopback TLS identity."""
import json
from pathlib import Path
import re
import select
import subprocess
import sys
import tempfile


def main():
    if sys.platform != "darwin":
        raise RuntimeError("This check exercises the signed macOS app and requires macOS.")
    root = Path(__file__).resolve().parent.parent
    project = root / "tests/ReceiverProbeChecks/ReceiverProbeChecks.csproj"
    app = root / "build/macos.noindex/MacBridge.app"
    if not app.exists():
        raise RuntimeError("Build the signed app with scripts/build-macos.sh first.")
    subprocess.run(["dotnet", "build", str(project), "-c", "Release", "--nologo"],
                   check=True, timeout=60, stdout=subprocess.DEVNULL)
    output = Path(tempfile.mkdtemp(prefix="tls-probe-check-", dir=root / "build"))
    server_binary = project.parent / "bin/Release/net10.0/ReceiverProbeChecks.dll"
    mutual = "--mutual" in sys.argv
    server_mode = "--serve"
    if mutual:
        identity_report = json.loads(subprocess.check_output(
            [str(app / "Contents/MacOS/MacBridge"), "--tls-identity"], timeout=20, text=True))
        if not identity_report.get("passed"):
            raise RuntimeError("Provision the Mac identity first.")
        server_mode = "--serve-paired=" + identity_report["fingerprint"]
    server = subprocess.Popen(["dotnet", str(server_binary), server_mode],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        if not select.select([server.stdout], [], [], 10)[0]:
            raise RuntimeError("Local TLS server did not become ready in time.")
        identity = json.loads(server.stdout.readline())
        pin = identity["fingerprint"]
        if not re.fullmatch(r"[0-9A-F]{64}", pin) or identity["port"] != 54434:
            raise RuntimeError("Invalid local test identity.")
        wrong = ("0" if pin[0] != "0" else "1") + pin[1:]
        for name, fingerprint, expected in [("correct", pin, True), ("wrong", wrong, False),
                                             ("correct-again", pin, True)]:
            result_file = output / f"{name}.jsonl"
            subprocess.run(["open", "-W", "-n", "-a", str(app), "--stdout", str(result_file),
                            "--stderr", str(output / f"{name}.stderr"), "--args", "--probe-receiver",
                            "--host=127.0.0.1", "--port=54434", f"--fingerprint={fingerprint}"] + (["--mutual"] if mutual else []),
                           check=True, timeout=20)
            report = json.loads(result_file.read_text().splitlines()[-1])
            if report.get("passed") is not expected:
                raise RuntimeError(f"{name}: unexpected result: {report}")
            if not expected and "parmak izi" not in report.get("error", ""):
                raise RuntimeError(f"Wrong identity lacks a specific diagnostic: {report}")
            print(f"PASS: {name}", flush=True)
        print(f"Local-only results: {output}", flush=True)
    finally:
        server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait(timeout=5)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(f"TLS probe check failed: {error}")
