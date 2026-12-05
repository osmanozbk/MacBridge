# Wi-Fi laptop — six-minute repeat, December 3, 2026

M4 Air / 16 GiB, macOS 27.2.1 (26B131), Mac 0.1.8. HEAD `5fb5edf`, runtime diagnostics `1d0b22d`, VS 2026 build fix `e6e83bf`. Signed `build/MacBridge.app`: a restricted-context trust error disappeared when the same read-only verification ran with user-context access; no signature / trust setting changed.

The user pulled / ran the Wi-Fi laptop receiver. Discovery: MacBridge-OSMAN, 192.168.1.15: 54433. Windows GPU / driver / RAM / OS build/power mode were not recorded. Mac AC / 80% / not charging; brightness / background / network band / signal uncontrolled. The user approved the short code; laptop trust replaced desktop trust without copied IP / fingerprint. Initial mostly static normal connection stopped explicitly after 34 s / 258 encoded, not an FPS sample. The reported run reused saved mTLS identity.

The [earlier Ethernet desktop](windows-validation-20261127.md) failed at 302 s. This is different Windows hardware / network, so success neither fixes that cause nor measures Ethernet versus Wi-Fi.

Command: `--stream-paired --host=192.168.1.15 --fps=60 --continuous-test --seconds=360`. Own-display animation only, no recording. 1080p SDR NV12, hardware-required H.264, target 12 Mbit / s, SCK queue 3, encoder bound 2, network credit 1; ACK deadlines 2 s first / 250 ms later unchanged. Foreground / open-screen use was requested but not confirmed for the entire duration. No uninterrupted visual / scan-out observation is claimed. Mac UI was untouched. External 1 Hz app / WindowServer CPU / RSS sampling excluded first 120 s; footprint at 120 / 300 s. Test-only caffeinate -i ended afterward without persistent power / permission changes.

| Measure | Result |
| --- | ---: |
| External resource window | 360.005 s |
| Mac encoded / packet prepared / ACK | 19429 / 19428 / 19428 |
| User's Windows received / displayed | 19428 / 19428 |
| ACK cadence | 53.97 FPS |
| Mac ACK mean / max | 6.98 / 87.81 ms |
| Encoder mean / max | 7.79 / 42.56 ms |
| Windows decoder mean / max | 1.63 / 69.29 ms |
| Windows queue mean / max | 0.09 / 11.70 ms |
| Windows TLS ACK write mean / max | 0.45 / 0.88 ms |
| Windows last frame / written ACK sequence | 19427 / 19427 |
| Windows last queue / decoder / TLS | 0.10 / 1.68 / 0.29 ms |
| Windows receive→ACK last / max | 2.06 / 70.32 ms |
| Encoder peak / final in flight | 1 / 0 |

passed, manualStopRequested and restoredDisplay were true; invalid frames zero. Explicit timed stop occurred at 360 s without timeout, with cleanup. Final encoder output 19429 was never packet-prepared; transmitted / prepared 19428 matches both endpoints, not a lost network packet. Zero-based final sequence 19427 and “waiting for next frame” are consistent.

ACK includes TLS / network / scheduling / decoder-presentation submission, not pure RTT / optical latency. Windows receive→ACK uses one Stopwatch clock. Stage maxima may come from different frames and must not be added; displayed count is not physical scan-out proof.

After warm-up, 240.0 s: app CPU 22.19% (one core = 100), RSS mean 100.00 / initial 101.97 / peak-final 103.91 MiB; full-run RSS peak 104.17 MiB. Fixture rendering and diagnostics are included. Footprint 118.126→118.173 MiB at 120 / 300 s (~0.047 MiB), not a 30-minute / leak acceptance. Raw first / last windows cover the same 240 s, not independent repeats. Shared WindowServer mean CPU 37.69%, RSS 138.70→150.50 MiB, without baseline attribution. Windows resources / GPU / watts / battery were not measured or compared against unlike previous runs.

Raw records / script: ignored `build/wifi-repeat-20261203-8rqrv4ch`; Windows values came from the user's text. Production code did not change. This synthetic six-minute run met 50–60; prior Ethernet root cause, 30-minute transport, 20 same-process cycles, GPU / resources / real-content / latency and controlled Mac energy remained open at this date. [Plan](work-plan.md).
