#!/usr/bin/env python3
"""Short paired-stream resource check. Move only a test window during preparation."""
import argparse
from datetime import datetime, timezone
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', required=True)
    parser.add_argument('--prepare-seconds', type=int, default=60)
    args = parser.parse_args()
    if not 40 <= args.prepare_seconds <= 120:
        parser.error('Preparation must be 40–120 seconds for the baseline window.')
    root = Path(__file__).resolve().parent.parent
    output = Path(tempfile.mkdtemp(prefix='paired-resources-', dir=root / 'build'))
    spec = importlib.util.spec_from_file_location('process_metrics', root / 'scripts/measure-process.py')
    metrics = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(metrics)
    log = output / 'video.jsonl'
    process = subprocess.Popen(['open', '-n', '-W', str(root / 'build/macos.noindex/MacBridge.app'),
        '--stdout', str(log), '--stderr', str(output / 'stderr'), '--args', '--stream-paired',
        '--host=' + args.host, '--fps=60', '--seconds=30', '--desktop-content',
        '--prepare-seconds=' + str(args.prepare_seconds)])
    print(json.dumps({'output': str(output)}), flush=True)

    def event(kind, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            for line in log.read_text().splitlines() if log.exists() else []:
                try:
                    row = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if row.get('type') == kind:
                    return row, time.monotonic()
                if row.get('type') == 'video-result':
                    raise RuntimeError('Stream ended before ' + kind + ': ' + str(row.get('error')))
            if process.poll() is not None:
                raise RuntimeError('App exited before ' + kind)
            time.sleep(0.1)
        raise TimeoutError('Missing event: ' + kind)

    ready, prepared_at = event('desktop-ready', 20)
    pid = ready['pid']
    servers = subprocess.check_output(['pgrep', '-x', 'WindowServer'], text=True).split()
    if len(servers) != 1:
        raise RuntimeError('Expected exactly one WindowServer process')
    targets = {'app': pid, 'windowServer': int(servers[0])}

    def footprint(name):
        path = output / (name + '-footprint.json')
        result = subprocess.run(['footprint', '--pid', str(pid), '--noCategories', '-j', str(path)],
                                capture_output=True, text=True)
        if result.returncode:
            raise RuntimeError('Footprint access failed')
        return json.loads(path.read_text())['total footprint']

    def measure(name):
        def utc_now():
            return datetime.now(timezone.utc).isoformat()
        before = footprint(name + '-before')
        readings = []
        start = time.monotonic()
        for index in range(21):
            if index:
                time.sleep(max(0, start + index - time.monotonic()))
            row = {'utcBeforeSample': utc_now()}
            for label, target in targets.items():
                stamp, cpu, rss, identity = metrics.sample(target)
                row[label] = dict(time=stamp, cpu=cpu, rssKiB=rss, identity=identity)
            row['utcAfterSample'] = utc_now()
            readings.append(row)
        summary = dict(phase=name, utcFirstSample=readings[0]['utcBeforeSample'],
                       utcLastSample=readings[-1]['utcAfterSample'], footprintBeforeBytes=before,
                       footprintAfterBytes=footprint(name + '-after'))
        for label in targets:
            first, last = readings[0][label], readings[-1][label]
            if first['identity'] != last['identity'] or last['cpu'] < first['cpu']:
                raise RuntimeError('Process identity changed during measurement')
            elapsed = last['time'] - first['time']
            summary[label] = dict(seconds=elapsed,
                cpuPercentOneCore=100 * (last['cpu'] - first['cpu']) / elapsed,
                initialRSSMiB=first['rssKiB'] / 1024,
                peakRSSMiB=max(row[label]['rssKiB'] for row in readings) / 1024,
                lastRSSMiB=last['rssKiB'] / 1024)
        (output / (name + '.json')).write_text(json.dumps(dict(summary=summary, readings=readings), indent=2))
        return summary, readings[0]['app']['time'], readings[-1]['app']['time']

    # Finish the 20-second baseline five seconds before connection begins.
    time.sleep(max(0, prepared_at + args.prepare_seconds - 25 - time.monotonic()))
    baseline, _, baseline_end = measure('display')
    _, active_at = event('video-active', 35)
    time.sleep(3)
    active, active_start, active_end = measure('stream')
    video, _ = event('video-result', 25)
    process.wait(timeout=10)
    bounds = (baseline_end < prepared_at + args.prepare_seconds - 1 and
              active_start >= active_at + 2 and active_end < active_at + 27)
    functioning = bool(video.get('passed') and video.get('restoredDisplay') and
                       video['encoding']['inFlight'] == 0 and video['encoding']['invalidFrames'] == 0 and
                       video['acknowledgedFrames'] == video['encodedFrames'])
    fps = video.get('transfer', {}).get('acknowledgedFramesPerSecond', 0)
    report = dict(validResourceWindow=bounds and functioning,
        target50To60Met=50 <= fps <= 60, baseline=baseline, active=active, video=video,
        phaseTiming=dict(preparedObservedMonotonic=prepared_at, activeObservedMonotonic=active_at,
                         baselineLastSampleMonotonic=baseline_end, activeFirstSampleMonotonic=active_start,
                         activeLastSampleMonotonic=active_end),
        limitations='Short ordered run; 100% CPU=one core. RSS differs from footprint. '
                     'WindowServer is shared. No watts, battery life or system-total GPU/media measurement.')
    (output / 'result.json').write_text(json.dumps(report, indent=2))
    print(json.dumps(report), flush=True)
    if not report['validResourceWindow']:
        raise RuntimeError('Resource windows or stream validation failed; do not treat as accepted measurement')


if __name__ == '__main__':
    main()
