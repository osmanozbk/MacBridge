#!/usr/bin/env python3
"""Signed Mac: synthetic display -> hardware H.264 -> mTLS -> bounded .NET parser.
No pixel files, production trust edits, or real Windows decoder assertions.
"""
import json
from pathlib import Path
import select
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
app = root / 'build/macos.noindex/MacBridge.app'
project = root / 'tests/ReceiverProbeChecks/ReceiverProbeChecks.csproj'
subprocess.run(['dotnet', 'build', str(project), '-c', 'Release', '--nologo'], check=True, stdout=subprocess.DEVNULL)
local = json.loads(subprocess.check_output([str(app / 'Contents/MacOS/MacBridge'), '--tls-identity'], text=True, timeout=20))
if not local.get('passed'):
    raise RuntimeError('Mac identity must be provisioned first')
output = Path(tempfile.mkdtemp(prefix='video-check-', dir=root / 'build'))
for mode in ['correct', 'correct-30', 'correct-static', 'delay-ack', 'wrong-ack', 'stall', 'disconnect', 'wrong-ready']:
    normal = mode in ('correct', 'correct-30', 'correct-static')
    successful = normal or mode == 'delay-ack'
    server = subprocess.Popen(['dotnet', str(project.parent / 'bin/Release/net10.0/ReceiverProbeChecks.dll'),
                               '--serve-video=' + local['fingerprint']] + ([] if normal else ['--' + mode]),
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        if not select.select([server.stdout], [], [], 10)[0]:
            raise RuntimeError('Video test server not ready')
        peer = json.loads(server.stdout.readline())
        result_file = output / (mode + '.jsonl')
        subprocess.run(['open', '-n', '-W', str(app), '--stdout', str(result_file),
                        '--stderr', str(output / (mode + '.stderr')), '--args', '--validate-video',
                        '--host=127.0.0.1', '--port=' + str(peer['port']), '--fingerprint=' + peer['fingerprint'],
                        '--fps=' + ('30' if mode == 'correct-30' else '60'),
                        '--seconds=' + ('8' if mode == 'correct-static' else '5' if normal else '4')] +
                       (['--static-pattern'] if mode == 'correct-static' else []), check=True, timeout=35)
        report = json.loads(result_file.read_text().splitlines()[-1])
        if report['passed'] != successful or not report['restoredDisplay']:
            raise RuntimeError(f'{mode}: {report}')
        if report['frameRate'] != (30 if mode == 'correct-30' else 60):
            raise RuntimeError('Incorrect FPS profile')
        if report['passed']:
            transfer = report['transfer']
            assert transfer['frames'] == report['acknowledgedFrames']
            assert transfer['acknowledgementRoundTrip']['samples'] == transfer['frames']
            assert transfer['activeSeconds'] > 0 and transfer['acknowledgedFramesPerSecond'] > 0
            assert report['encoding']['completeCaptureFrames'] >= report['encodedFrames']
        diagnostic = report.get('transfer', {}).get('failureDiagnostic')
        if successful:
            assert diagnostic is None
        elif mode != 'wrong-ready':
            assert diagnostic is not None and diagnostic['sequence'] == 0
            assert diagnostic['packetBytes'] > 0 and diagnostic['pendingMilliseconds'] >= 0
            if mode == 'stall':
                assert diagnostic['pendingMilliseconds'] >= 1999
                assert diagnostic['timeoutHandlerDelayMilliseconds'] >= 0
                assert diagnostic['localSendCompleted']
            else:
                assert diagnostic.get('timeoutHandlerDelayMilliseconds') is None
        else:
            assert diagnostic is None
        if mode == 'correct' and report['acknowledgedFrames'] == 0:
            raise RuntimeError('No video acknowledged')
        if mode == 'wrong-ready' and report['encodedFrames'] != 0:
            raise RuntimeError('Capture started before receiver readiness')
        if not successful and not report.get('error'):
            raise RuntimeError('Failure diagnostic missing')
        print(f'PASS: {mode}: {report}', flush=True)
    finally:
        if server.poll() is None:
            server.terminate()
        try:
            server.wait(timeout=5)
        except subprocess.TimeoutExpired:
            server.kill()
            server.wait(timeout=5)
print('Local synthetic video results:', output)
