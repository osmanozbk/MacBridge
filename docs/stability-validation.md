# Lifecycle and long-run validation — November 6, 2026

Local Mac capture / encoding only, no Windows / network / presentation / optical latency. [Earlier capture](capture-validation.md).

Changes: concurrent stops await the same cleanup task and block restart until released; sleep / display-sleep / session-inactive closes frame admission synchronously before async SCK / VT / display cleanup; own display disappearance / mirroring / non 1080p stops event-driven without scanning; media work-item autorelease pools drain. No per-frame Task / pixel copy / UI update. Developer duration 1–1800 s, normal experiment 30 s; invalid duration / early finish does not pass.

M4 Air / 16 GiB / macOS 27.2(26B123), Xcode 27.2(27B52) / Swift 6.4.2, Apple Development signed Release, permission ready, target 14. Own Canvas 1080p / 1× / SDR Rec. 709 NV12, hardware-required H.264, cap 30, provisional 12 Mbit / s, SCK queue 3 / encoder 2. Bitstream counted / discarded; drawing included in CPU / RSS.

Power changed AC 55% discharging→Battery 51% discharging; AC Low Power Mode off. Brightness / temperature / apps uncontrolled; percentage change is not app energy. Test-only `caffeinate -i -w PID -t 1860` prevented idle system sleep, not lock / display sleep, without persistent settings. External ps sampled app / shared WindowServer at~1 Hz. 100% is one core, RSS not footprint / unified memory, shared RSS not summable, no GPU / helpers / watts. One run, not three-repeat acceptance.

## Lifecycle checks

| Check | Result / limit |
| --- | --- |
| Swift Testing | 13 passed including 20 display cycles, explicitly enabled hardware / display tests. |
| Concurrent stop | Both returned after display / pending-work cleanup on this device. |
| System event during creation | Canceled pending create, no remaining display; programmatic. |
| Synchronous admission | 100 samples after closure were ignored; synthetic buffers / real encoder. |
| Synthetic sleep at 5 s | 145 encoded, 0 skipped / final in flight, restored; Mac never physically slept. |
| Own mode change at 5 s | 1280 × 720 detected; 148 encoded, 0 skipped / final in flight, restored; no physical / user-app change. |
| SIGKILL during capture | Only diagnostic PID killed; original physical IDs / dimensions / positions / mirroring restored, not every crash type. |

Own fixture window intersected a remaining visible display after notification / mode cleanup. Other apps were not tested. SIGKILL closes the process / window, so it does not verify window recovery.

## Real-lock limitation found

At~minute 10 frame counts stopped; later CUA reported a locked Mac. It was not unlocked automatically and security settings stayed intact. The timed process kept running: NSWorkspace events did not fully release resources for this real lock. No complete frames is different from complete cleanup. Encoding later resumed, so the remainder was not entirely static. This is a mixed active / locked 30-minute record, **not uninterrupted motion**. Immediate lock cleanup / controlled restart remained open at that date. Screen content was not inferred from counts or recorded.

## Long result

Requested / completed 1800 s, passed=true, displays restored / own window visible. Test contract passed, not sustained 30 FPS.

| Measure | Result |
| --- | --- |
| Received / encoded / skipped | 46579 / 45544 / 0 |
| Invalid / non-complete | 0 / 1035 |
| Final / peak in flight | 0 / 2 |
| Encoded bytes (not saved) | 41071701 |
| Submit→callback mean / max | 7.79 / 59.94 ms |
| Highest thermal state | 0(nominal) |

Encoder callback duration excludes capture / network / decode / presentation. Encoded / 1800 is a mixed average, not sustainable motion FPS. Before lock, 120–540 s CPU mean app 15.11% / WindowServer 37.11%; first 544 s encoded 15632 / skip 0 (~28.7 FPS), still not repeated product budget.

First 120 s excluded for warm-up. RSS medians compare 120–420 s with final 300 s; CPU p95 from post-warm-up one-second samples, full mean time-weighted.

| Process | Span / samples | Full mean CPU | RSS initial / peak / final MiB | First→last 5-minute median RSS | Post-warm-up CPU p95 |
| --- | --- | --- | --- | --- | --- |
| App including Canvas | 1781.2 s / 1760 | 14.72% | 104.34 / 111.19 / 104.31 | 104.50→102.36 MiB | 16.86% |
| Shared WindowServer | 1800.0 s / 1779 | 30.93% | 365.59 / 449.97 / 236.52 | 365.55→248.38 MiB | 42.31% |

App RSS rose~104.5→111.2 then returned~104.1 by minute 25. Allocations / Leaks did not isolate it; no fixed-memory / leak guarantee. WindowServer includes the whole session / lock screen. Low CPU after lock is not motion cost. App sampler attached after launch and ended process_unavailable on normal exit, excluding parts of startup / shutdown; WindowServer sampler completed. Intervals were not exactly equal. Raw JSON / display lists stayed local.

Small changes remained in existing classes, without services / packages / layers. Physical lock / sleep / wake, permission withdrawal, other windows, repeated energy and Allocations / Leaks remained separate. No network / 20 connection cycles / fixed 60 / battery acceptance.

Final public display list matched original IDs / dimensions / positions / mirroring; caffeinate / assertion ended; strict signature passed. Normal app reopened permission-ready / display-off.

## November 27 repeat

Runtime `c25cc22` completed uninterrupted 1800-second cap 60 local capture: 80560 encoded / 6 skipped / final inFlight 0 / restored displays, CPU / RSS / three footprints. This supersedes neither Windows / network nor energy acceptance. [Mac-only record](mac-only-validation.md) includes UI interaction and measurement limits.
