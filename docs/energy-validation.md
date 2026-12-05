# Energy comparison — November 10, 2026

The short estimated-power collection worked, but **did not isolate MacBridge's added energy cost**. CPU / RSS are not watts or battery hours. [Standard measurement plan](performance.md) remains open.

## Method and preparation

Mac AC / battery 80% / not charging, Low Power Mode off. Planned same brightness / power / content, saved Windows receiver, cap 60 within the then-current 30-second developer limit. Installed powermetrics help / manual describe estimated CPU / GPU / ANE rails suitable for same-device comparisons, not a precise or cross-device meter. Their sum excludes complete display / Wi-Fi / DRAM / media-engine / system consumption; plugged-in battery current is not whole-device power.

[Apple Power Profiler](https://developer.apple.com/documentation/xcode/measuring-your-app-s-power-use-with-power-profiler) full DocC was read November 10 UTC; it described iPhone / iPad availability, so it was not represented as a validated Mac total-watt tool. Installed powermetrics was chosen without a new runtime / service / telemetry / system setting.

A password-free one-second sudo -n attempt required authentication and produced no data; this was macOS authentication, not automatic-review rejection. The user received a bounded 240-sample / ~four-minute Apple-tool command, entering credentials only in Terminal. It wrote CPU / GPU / ANE / battery / thermal to ignored build without task / process sampling or password storage.

External measurement gained UTC start / end and monotonic phase bounds, matching only power intervals wholly within actual 20-second display / stream windows. Missing units / timestamps produce no watt result. Source: same local Safari text / scroll document on the virtual screen. A single sequential short comparison is not three repeats / 10-minute acceptance or 30–60-minute unplugged battery testing.

## Actual runs

The user authenticated / run the command and refreshed Windows; output freshness checked. 240 samples: first header 15: 53: 46, final 15: 57: 49 (+03: 00), collection completed. First transport failed at ~24 s on ACK deadline: 1221 encoded / 1220 ACK, validResourceWindow=false. Its CPU / power was excluded.

Second run under the same power log / protocol / bitrate / credit completed. Preparation 45 s; fixture moved / filled before sampling. Signed Release 243fede with external UTC / monotonic markers. Thirty seconds / cap 60: 1598 encoded / 1598 ACK, 52.929 ACK / s; passed / restoredDisplay / validResourceWindow / target 50To60Met true, invalid / final in flight zero. No media / network / Windows runtime change.

Local CPU windows: display-only 15: 56: 37.100–15: 56: 57.117; stream 15: 57: 05.738–15: 57: 25.762. Mac CPU 0.40 / 15.04% one-core, shared WindowServer 45.52 / 42.82%, active RSS peak 108.94 MiB. The power collector was running, so these are not savings versus older collector-free samples. WebKit / other apps / media helpers were not separated. Start / end AC / 80% / not charging; no numeric backlight field, so requested stable brightness was not independently measured.

## Power selection and results

[Analyzer](../scripts/summarize-power.py) reads explicit mW / W, converts to watts and maps +0300 headers to UTC. Whole-second header resolution requires one-second margins on both ends; 17 samples remained per 20-second phase, spanning 17.301 s baseline / 17.272 s streaming. Trimming no longer preserves one complete content cycle; stop / motion proportions are not exactly equal.

Use the common CPU / GPU / ANE summary and reported Combined Power. A separate GPU sampler can repeat GPU with rounding differences; it must not be added again / replaced. Means are weighted by actual durations. Missing unit / time / field, inadequate coverage, failed video or missed target rejects the result. The first failed run was not admitted.

| Estimated reported rail | Display only | Stream |
| --- | ---: | ---: |
| Mean CPU | 1.710 W | 1.245 W |
| Mean GPU | 0.379 W | 0.547 W |
| Mean ANE | 0.000 W | 0.000 W |
| Mean reported CPU + GPU + ANE | 2.089 W | 1.792 W |
| Reported combined min–max | 1.083–6.346 W | 1.294–2.507 W |

All selected samples: thermal Nominal, battery 80%. Zero ANE does not mean all media hardware uses zero power. These rails are not whole-Mac / app-isolated / wall / battery-meter readings.

Raw stream-minus-baseline mean: −0.297 W; GPU +0.167 W, CPU −0.464 W. This establishes neither savings, zero overhead nor an added cost of 0.297 W. Baseline reached 6.346 W; background / content / warm-up / estimate uncertainty was uncontrolled. The unexplained high sample was retained; filters / windows were not changed to favor the outcome.

Collection / UTC mapping was verified, not a reliable additional-power or battery budget. Next energy work needs quieter matched backgrounds, full cycles, longer A / B / A / B or balanced repeats. The historical 30-second test ceiling was not relaxed just for this check; current daily sessions are separate. Battery comparison needs matched unplugged sessions.

## Validation and files

Two Python tests passed mW conversion, UTC / +0300 / edge exclusion, no duplicate GPU counting, unknown-unit rejection and failed / off-target workload rejection. Real external sampling rejected the first run and accepted the second with UTC / monotonic JSON. Only the test Safari window closed, preserving user tabs; display removed.

Ignored power: build/energy-check-2026-11-10/power.txt and summary.json; rejected resources build/paired-resources-i296wo0b/, accepted build/paired-resources-u_0tgoxm/. No raw system files / passwords committed.

```sh
python3 scripts/summarize-power.py --power-log build/energy-check-2026-11-10/power.txt --resource-result build/paired-resources-u_0tgoxm/result.json
python3 -m unittest discover -s tests -p test_power_summary.py
```
