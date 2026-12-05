# Video-stage timing — 0.1.6

November 7, 2026. Diagnose cap-60 cadence without changing single credit, protocol, queues or deadlines. CLI records bounded totals / means / maxima, no per-frame logs / history / Tasks. Detailed Mac timings stay off in normal GUI.

## Counter meaning

- packetPreparation: encoded sample→bounded Annex B packet.
- acknowledgementRoundTrip: packet ready→ACK, including TLS / both network directions / Windows scheduling / decoder-presentation submission, not pure RTT / optical latency.
- reservationCycle: raw admission→ACK. First sample is separate; steadyAverageMilliseconds excludes it but does not guarantee steady state.
- activeSeconds: first admission→last ACK; acknowledgedFramesPerSecond uses it. mediaFramesPerSecond uses intervals between first / last acknowledged media timestamps.
- completeCaptureFrames counts valid complete source frames. networkGateRejections includes retries, not unique lost frames; pendingRawReplacements counts overwritten pending raw content.
- Encoder timing ends at VideoToolbox callback entry before packet / send work; older callback-inclusive values are not directly equivalent.

Windows final summary reports decoder mean / max, queue mean and TLS ACK write time. Decoder includes native decode / GPU-presentation submission, not GPU completion / pixel latency; TLS write is not RTT. Esc exposes selectable results. Timing runs only during active reception.

## Initial short runs

M4 Air / 16 GB / macOS 27.2 / Release, Wi-Fi laptop, Mac AC / Low Power Mode off, 1080p SDR H.264 / cap 60 / moving fixture / ~10 s. No matched warm-up / repeats.

| Measure | First run |
| --- | --- |
| Encoded / ACK | 508 / 508 |
| Admission→last ACK | 10.031 s |
| ACK cadence | 50.64 FPS |
| Encoder mean / max | 7.86 / 37.23 ms |
| Packet mean / max | 0.079 / 0.157 ms |
| ACK mean / max | 7.23 / 74.98 ms |
| ACK mean excluding first | 7.10 ms |
| Admission→ACK mean | 15.18 ms |
| Complete source / raw replacements | 513 / 5 |
| Cleanup / display restoration | passed |

Windows was old: no decoder / queue / displayed figures. 508 means input ACKs; change versus 398 is not a controlled optimization gain. Separate network-free 10-second same fixture encoded 561, zero skipped, encoder 8.17 mean / 28.64 max ms, peak 2, nominal. Neither established fixed 60; source drawing / WindowServer / capture and network effects need separation, not an unsupported queue expansion. CPU / RAM / energy / GPU / optical latency unmeasured.

Eight timing / first-sample / counter and hardware 30 / 60 / invalid / pause / packet checks passed. Local mTLS correct profiles / delayed-wrong ACK / stall / disconnect / wrong ready are not physical Windows decoding. Sources: [Dispatch uptime](https://developer.apple.com/documentation/dispatch/dispatchtime/uptimenanoseconds), [Stopwatch](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.gettimestamp?view=net-10.0), [read-only TextBox](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.primitives.textboxbase.isreadonly?view=windowsdesktop-10.0). Mac uptime excludes sleep; lifecycle stops separately. Never subtract two device clocks. Targets 14 / .NET 10 retained.

CI [42361706325](https://github.com/osmanozbk/MacBridge/actions/runs/42361706325), 2162bb1, passed protocol / MSVC / WPF / native / window / FPS / full-screen / F11-Esc. [0.1.6 artifact](https://github.com/osmanozbk/MacBridge/actions/runs/42361706325/artifacts/13570027416), seven-day retention; downloaded EXE / DLL x64 and ZIP checked. Not physical GPU benchmarking.

## Updated laptop repeat

November 7, code 2162bb1 / document HEAD c870402, user reported updated receiver ready. Ten-second cap 60 fixture passed, empty stderr / display restored:

- 542 encoded / ACK, 10.044 s active, 53.96 FPS.
- Encoder 8.11 / 32.13 ms mean / max; packet 0.077 / 0.199; ACK 7.40 / 80.24, excluding first 7.27; admission→ACK 15.60 mean.
- Complete 547 / raw replacements 5 / peak encoding 1.

User confirmed Windows 542 / 542, decoder 1.89 mean / 68.00 max ms, queue 0.09, TLS 0.40. Successful Present counter, not optical / GPU-utilization proof. Low mean queue gives no evidence of sustained backlog. The contemporaneous interpretation rounded encoder to 8.12 plus ACK 7.40≈ 15.52 ms, close to 60's 16.67 ms budget with little jitter margin. Whether decoder max was startup is unknown; subtracting Windows averages from ACK is not pure Wi-Fi RTT.

Neither fixed 60 nor controlled gain versus 508. Bounded encode / ACK overlap was only a candidate experiment, **not implemented**; any such change must preserve sequence / total bytes / oldest ACK deadline and rerun stall / disconnect / wrong-ACK checks. Source 547 complete is also a limit.

## November 10: same-text detailed diagnostics

Earlier [three-stage](three-stage-resource-validation.md) Windows screenshot confirmed 190 / 190 and low decoder queue at 190 / 30≈6.3 FPS. CLI-only sendProcessing now measures send→contentProcessed local-stack work, not wire / peer / presentation delivery. Bounded total / peak / first counters, no queue / Task; GUI collectTimings=false avoids added clock reads.

--stream-paired --desktop-content --prepare-seconds=45 creates own virtual display, waits for test-window placement, then uses saved pinned mTLS. Preparation 0–120 s, then-current transport 1–30 s; desktop mode rejects --validate-video / --static-pattern and does not broaden diagnostic-fingerprint trust. Parser tests enforce these. Lock / sleep removing preparation display fails without automatic restart; no recording.

Signed source 5f127dd plus diagnostic changes, M4 Air / 16 GiB / macOS 27.2 / Xcode 27.2 / Swift 6.4.2 / target 14. Saved Windows 192.168.1.4 refreshed, identity unchanged. Same [fixture](../scripts/fixtures/text-scroll.html) in separate Safari window, moved / filled 1080p, 45-second preparation / 30-second cap 60 stream. Separate CLI / detailed timing differs from earlier GUI; no CPU / power comparison.

| Mac measure | Result |
| --- | ---: |
| Encoded / ACK | 1683 / 1683 |
| Active / ACK cadence | 30.091 s / 55.93 FPS |
| Complete source / span | 1703 / 30.075 s ≈ 56.63 FPS |
| Encoder mean / max | 8.747 / 38.611 ms |
| Packet mean / max | 0.081 / 0.376 ms |
| Local sendProcessing mean / max | 0.272 / 1.888 ms |
| ACK mean / excluding first | 7.749 / 7.580 ms |
| ACK first / max | 292.663 / 292.663 ms |
| Admission→ACK mean / excluding first | 16.582 / 16.395 ms |
| H.264 / framed bytes | 13,216,782 / 13,271,150 |

User Windows 1683 / 1683; decoder 1.76 / 259.84 ms mean / max, queue 0.08, TLS 0.33. The Windows max was not matched per-frame to Mac's first ACK; possible startup cost, not proven correlation. Do not reuse 190-run timings. passed / restoredDisplay true, invalid / final in flight 0 / peak 1, empty stderr. Gate rejects 785 / pending resubmissions 765 / replacements 20 are not all lost transmitted frames; 1683 of 1703 complete were encoded and all transmitted ACKed. Only test Safari window closed / user tabs retained.

This meets the user's provisional 50–60, not universal / fixed 60. Small stack / packet timings and ~16.4 ms first-excluded reservation cycle approach 16.67 ms; source itself~56.6 complete / s. No clock-difference / optical RTT inference. **Previous 6.3 FPS was not reproduced or explained.** Protocol / bitrate / encoder / credit / queues / Windows unchanged; this is no performance-fix claim. Process / diagnostic / network / startup differences are possible confounders, not selected causes. Retain bounded flow rather than spend resources forcing 60; capture the same report if slowness recurs. Sustained resource / energy remains separate.

Four Swift mode / timing / trust-scope tests and eight local real-encoder scenarios passed. Delayed loopback stack 0.151 ms versus ACK 81.631; normal 0.182 / 0.498 shows separation, not LAN performance. [NWConnection.SendCompletion](https://developer.apple.com/documentation/network/nwconnection/sendcompletion) full DocC read November 10 UTC: contentProcessed is stack completion, macOS 10.14+, target 14 unchanged; signed Release passed.

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-timing.jsonl --args --stream-paired --host=WINDOWS_IP --fps=60 --seconds=30 --desktop-content --prepare-seconds=45
```

Historical path above; current paths in development guide. After desktop-ready move only the test window; read final video-result separately from preparation. Ignored build/timing-desktop-2026-11-10/ and build/video-check-09ajkooj/ contain numeric checks, no pixels / keys.
