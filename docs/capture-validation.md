# Local capture and encoding — November 6, 2026

## Result and setup

The real virtual display → ScreenCaptureKit → hardware-required VideoToolbox H.264 path worked. Both moving-source tests ended automatically after 30 seconds without errors, with zero encoder frames in flight at shutdown and the original display set restored. At this stage there was no Windows / network transport; no image or bitstream was saved or sent.

Apple M4, 16 GiB, arm64 macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2, Release; 1920 × 1080, 1×, SDR / Rec. 709, video-range NV12, queueDepth 3, encoder limit 2, provisional 12 Mbit / s target. The source was the app's Canvas window on its virtual display. TimelineView scheduling does not guarantee a fixed drawing rate.

| Cap | Duration | Notifications | Encoded | Capacity / encoder skips | Peak in flight | Final displays |
| --- | --- | --- | --- | --- | --- | --- |
| 30 FPS | 30 s | 881 | 873 | 0 | 2 | Original set |
| 60 FPS | 30 s | 1706 | 1654 | 1 | 2 | Original set |

Session averages were about 29.1 and 55.1 encoded frames / s, not fixed 60 FPS. Notification counts include idle / startup / non-complete frames: 8 and 51 respectively were not submitted. There were no invalid frames or VideoToolbox errors. Submit-to-output callback averages were 9.27 / 8.88 ms; maxima 59.19 / 60.42 ms. These exclude capture start, input, network and Windows presentation, and are not end-to-end latency or stable percentile results.

## Static content and visible results

An earlier user screenshot showed 297 encoded / 1 skipped; it had no controlled source or process measurement. A subsequent 30-second static desktop run showed 874 notifications, 48 encoded, 1 skipped and no error. Unchanged / non-complete notifications avoided unnecessary encoding; no battery-saving percentage follows from this.

The first menu showed results only when submittedFrames > 0. The revised summary persists after completion and also exposes zero-frame / error results. The control window, completed result, display settings, removal, normal Cmd+Q and relaunch were inspected through accessibility and screenshots. Light / dark and comprehensive VoiceOver checks were still open.

## Preliminary CPU / RSS samples

These are not acceptance benchmarks: no sustained warm-up, matched durations or three repeats. Active tests include fixture rendering and the control window. Only app-process usage was measured; WindowServer, media helpers, GPU and power are excluded. RSS is not physical footprint.

| Condition | Usable interval | CPU (100% = one core) | Initial / final RSS (KiB) | Sampled peak |
| --- | --- | --- | --- | --- |
| Window open; display / test off | 18.015 s | 0.000% at ps resolution | 102992 / 102992 | 102992 KiB (~100.6 MiB) |
| Moving source, cap 30 | 21.250 s | 15.012% | 112656 / 112704 | 112720 KiB (~110.1 MiB) |
| Moving source, cap 60 | 7.080 s | 24.295% | 112640 / 112864 | 113024 KiB (~110.4 MiB) |

The sampler stopped with process_unavailable when active tests exited. Unequal windows cannot establish a 30→60 energy / CPU ratio. Short stable RSS does not prove absence of leaks; zero sampled CPU does not mean zero power.

## Hardware and ownership

The encoder explicitly requires hardware and has no software fallback. This machine's low-latency encoder returned -12900 (unsupported) for the optional UsingHardwareAcceleratedVideoEncoder query. Successful hardware-required creation and real encoding are the evidence; no extra Boolean was obtained. A supported false result or another query error rejects the session.

At most two frame tickets / timestamps are retained. VideoToolbox retains pixel buffers as needed; the app does not modify pixels or create PNG / NSImage copies. CompleteFrames precedes invalidation. Synchronous rejection / drop and asynchronous completion cannot complete a ticket twice. This is not a claim of system-wide zero copying.

## Permissions, signing and tests

After an ad-hoc rebuild, System Settings showed permission on while the new process preflight was false. The user authenticated with Touch ID and refreshed only MacBridge's entry using the correct .app. No database / security bypass occurred. Signing with the existing local Apple Development certificate preserved the ready state after rebuild / relaunch. Machines without that identity get an explicit ad-hoc fallback warning.

Eight Swift Testing tests passed: 20 display cycles, immediate cancellation, normal session, primary / empty display rejection, a two-frame bound under 128 concurrent requests, error / double completion, real hardware encoding and invalid dimensions / timestamps. Hardware tests ran alongside display cycles, affecting frame counts; this was functional verification, not an FPS benchmark.

Fixed cadence, repeated CPU / WindowServer / energy comparisons, 30-minute memory behavior, lock / sleep / permission withdrawal, other-app window recovery, crash behavior, Windows decoding, text quality and end-to-end latency were still open at this date. Later lifecycle fixes, 13 tests, mode changes, abrupt termination and a mixed 30-minute run are recorded in [stability validation](stability-validation.md). These short measurements remain historical.
