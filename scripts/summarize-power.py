#!/usr/bin/env python3
"""Match estimated powermetrics rails to validated UTC windows; no battery-life estimate."""
import argparse
from datetime import datetime, timedelta
import json
from pathlib import Path
import re

HEADER = re.compile(r'\*\*\* Sampled system activity \((.*?)\) \(([\d.]+)ms elapsed\) \*\*\*')
LABELS = dict(cpu='CPU Power', gpu='GPU Power', ane='ANE Power',
              combined='Combined Power (CPU + GPU + ANE)')


def read_samples(text):
    headers = list(HEADER.finditer(text))
    if not headers:
        raise ValueError('Unsupported or empty powermetrics sample format')
    samples = []
    for index, header in enumerate(headers):
        body = text[header.end():headers[index + 1].start() if index + 1 < len(headers) else len(text)]
        end = datetime.strptime(header[1], '%a %b %d %H:%M:%S %Y %z')
        seconds = float(header[2]) / 1000
        if seconds <= 0:
            raise ValueError('Nonpositive sample duration')
        watts = {}
        for key, label in LABELS.items():
            # First GPU value belongs to the CPU/GPU/ANE combined summary.
            # A separate GPU sampler may repeat a slightly different rounded value.
            value = re.search(r'^' + re.escape(label) + r': ([\d.]+) (mW|W)$', body, re.M)
            if not value:
                raise ValueError('Missing rail or unsupported unit: ' + label)
            watts[key] = float(value[1]) / (1000 if value[2] == 'mW' else 1)
        pressure = re.search(r'^Current pressure level: (.+)$', body, re.M)
        battery = re.search(r'^Battery: percent_charge: (\d+)$', body, re.M)
        samples.append(dict(start=end - timedelta(seconds=seconds), end=end, seconds=seconds,
                            watts=watts, thermal=pressure[1] if pressure else None,
                            batteryPercent=int(battery[1]) if battery else None))
    return samples


def summarize(resource, samples):
    if not resource.get('validResourceWindow') or not resource.get('target50To60Met'):
        raise ValueError('Resource run failed validation or target FPS; reject energy comparison')
    result = {}
    for phase in ['baseline', 'active']:
        window = resource[phase]
        first = datetime.fromisoformat(window['utcFirstSample'])
        last = datetime.fromisoformat(window['utcLastSample'])
        # Headers have whole-second timestamps: reserve one second at each boundary.
        chosen = [s for s in samples if s['start'] >= first + timedelta(seconds=1)
                  and s['end'] <= last - timedelta(seconds=1)]
        duration = sum(s['seconds'] for s in chosen)
        if len(chosen) < 10 or duration < 15:
            raise ValueError('Insufficient wholly contained power samples: ' + phase)
        result[phase] = dict(samples=len(chosen), sampledSeconds=duration,
            firstPowerStart=chosen[0]['start'].isoformat(), lastPowerEnd=chosen[-1]['end'].isoformat(),
            averageWatts={k: sum(s['watts'][k] * s['seconds'] for s in chosen) / duration for k in LABELS},
            minimumWatts={k: min(s['watts'][k] for s in chosen) for k in LABELS},
            maximumWatts={k: max(s['watts'][k] for s in chosen) for k in LABELS},
            thermalStates=sorted({s['thermal'] for s in chosen if s['thermal'] is not None}),
            batteryPercents=sorted({s['batteryPercent'] for s in chosen if s['batteryPercent'] is not None}))
    result['observedActiveMinusBaselineWatts'] = {
        k: result['active']['averageWatts'][k] - result['baseline']['averageWatts'][k] for k in LABELS}
    result['limitations'] = ('Estimated system CPU/GPU/ANE rails only, not total Mac or app-only power. '
        'Single short ordered comparison cannot establish causal savings or battery life. '
        'Boundary trimming does not preserve an exact full animation cycle.')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--power-log', type=Path, required=True)
    parser.add_argument('--resource-result', type=Path, required=True)
    args = parser.parse_args()
    result = summarize(json.loads(args.resource_result.read_text()), read_samples(args.power_log.read_text()))
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
