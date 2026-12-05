# Wi-Fi laptop — 30-minute stream, December 3, 2026

## Setup

M4 Air / 16 GiB, macOS 27.2.1 (26B131), signed Mac 0.1.8 in `build/MacBridge.app`. HEAD `2e9dc41` was documentation; latest app change `a8fea2e` concerned Windows full-screen status return, Mac UI source `8591b69`. No new source change. The user reported pulling / running Windows and choosing Ready to connect; binary commit was not independently read.

Saved Wi-Fi MacBridge-OSMAN at 192.168.1.15: 54433, existing pinned mTLS, no new trust / permissions. Windows GPU / driver / OS / power mode unrecorded. Mac began AC / 80% / not charging; brightness / background / signal uncontrolled.

An initial attempt before receiver readiness failed after 10 s with zero frames and successful cleanup; excluded (`build/product-long-20261203-0_kvz19i`). After user readiness, a separate process ran `--stream-paired --host=192.168.1.15 --fps=60 --continuous-test --seconds=1800`. Own-display synthetic bar only, not real document / video / clarity testing. 1080p SDR NV12, hardware-required H.264, target 12 Mbit / s, SCK queue 3, encoder 2, single credit and ACK deadlines unchanged.

External 1 Hz CPU / RSS sampling generated model summaries every five minutes, excluding the first 120 s. Footprint at 120 / 900 / 1700 s. Test-only caffeinate -i ended afterward, without persistent power changes. Foreground / open-screen use was requested but not continuously confirmed. User supplied final counters; no uninterrupted visual observation is claimed.

## Result

| Measure | Result |
| --- | ---: |
| Active transport | 1800.073 s |
| Mac encoded / ACK | 85514 / 85514 |
| Windows received / displayed | 85514 / 85514 |
| Mean ACK cadence | 47.506 FPS |
| Mac ACK mean / max | 8.46 / 208.45 ms |
| Encoder mean / max | 7.82 / 43.90 ms |
| Windows decoder mean / max | 1.82 / 104.64 ms |
| Windows queue mean / max | 0.09 / 9.14 ms |
| Windows TLS ACK write mean / max | 0.44 / 1.20 ms |
| Last frame / written ACK sequence | 85513 / 85513 |
| Windows last queue / decoder / TLS | 0.08 / 1.86 / 0.56 ms |
| Windows receive→ACK last / max | 2.51 / 106.83 ms |
| Encoder peak / final in flight | 1 / 0 |

passed, continuousTest, manualStopRequested and restoredDisplay were true; no failureDiagnostic / error. Explicit timed stop removed the virtual display. Zero-based sequence 85513 matches 85514 total; Windows was “waiting for next frame.”

Equal transmitted counts do not mean every source frame was sent. Mac received 97671 samples, classified 7558 ignored and 90113 complete; recorded 15212 network-credit rejects / skips, 10613 pending raw resubmissions and 4579 raw replacements. Counters describe different events and cannot be summed into a loss percentage. Invalid samples zero.

ACK is not pure RTT / optical latency. Windows receive→ACK uses its local clock only. Maxima can come from different frames and must not be added. Displayed count does not prove every physical refresh.

## Mac resources

After 120-second warm-up, 1680 seconds: CPU mean 22.70% (100% = one core), RSS mean 76.13 MiB, initial 93.89 / final 71.63; full-run peak 107.61. First / last independent ~five-minute windows: CPU 20.54 / 24.59%, RSS mean 91.46 / 67.02 MiB. This includes Canvas fixture, capture / encode / transport and diagnostics, not isolated encoder cost.

Footprint at 120 / 900 / 1700 s: 120.876 / 119.579 / 121.564 MiB, initial-final ~+0.69 MiB without a clear monotonic rise. One run does not prove leak freedom or universal budgets; falling RSS is not an optimization saving.

Shared WindowServer CPU mean 36.95%, RSS peak 268.92 MiB; no baseline attribution. Watts / battery, Windows process resources and separate thermal samples were absent. No controlled A / B or savings percentage.

## Acceptance limits

This hardware / content passed a single 30-minute stability check. Mean 47.5 FPS is below the accepted 50–60 target, so cadence acceptance did not pass; bounds were not raised to force 60. The prior Ethernet desktop cause, 20 same-process cycles, real-content / clarity / latency, controlled energy / battery and sleep / permissions remain open. Automatic full-screen exit at completion was not independently confirmed.

Raw JSONL / resources / footprint / orchestrator: ignored `build/product-long-20261203-trqjgxt6`; Windows values are user text. [Plan](work-plan.md), [product stage](product-beta.md), [six-minute run](wifi-laptop-validation-20261203.md).
