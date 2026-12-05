# Mac validation without Windows — November 27, 2026

Starting source `c25cc22`. Production media / network logic, queues, bitrate, cap and trust were unchanged. Existing checks were rerun and work separated by Windows dependency. No real Windows app / decoder ran.

M4 Air arm64, macOS 27.2.1(26B131), Xcode 27.2(27B52), Swift 6.4.2, .NET 10.0.301, target macOS 14. AC / 80% / not charging; brightness / Low Power Mode / background / temperature not controlled. Not energy / battery or a version comparison.

## Rerun results

| Check | Evidence / limit |
| --- | --- |
| Signed Release | Build passed using cached pinned sources; existing Protobuf CMake policy deprecation warning was nonfatal. |
| Default Swift | 36 registered, 15 opt-in skipped, remaining passed. Swift Testing summary matters, not XCTest's zero-test line. |
| Hardware encoder | Five explicit tests: 30 / 60 synthetic frames respectively, peak bound 2, invalid input / pause / Annex B / metadata. Not actual display cadence. |
| Display / lifecycle | Ten explicit tests: 20 create / remove, repeat stop / cancel / synthetic lock / public placement-resolution-mirroring. No physical sleep / permission withdrawal. |
| Local video | Eight 30 / 60 / static / delayed-wrong-missing ACK / disconnect / wrong-ready scenarios cleaned displays, ignored `build/video-check-l9nsc75a`; .NET localhost, not Windows GPU / network. |
| C# protocol | Fragmented reads, clean / partial EOF, preallocation sizes, sequence / timestamps / SPS / PPS / IDR / NAL passed. |
| C# listener | Keepalive, post-mTLS cancellation, task / handler cleanup and port reuse passed. |
| Native UKEY2 | 20 temporary agreement / approval / encrypted identity / replay / boundary sessions passed; expected replay errors accompany PASS summary. |
| C# pairing / Swift interop | Native bridge / approval / encrypted identity / replay / truncation / cancel and same-code exchange passed; no permanent user trust writes. |
| Power-summary tool | Two tests passed unit / window / duplicate-GPU / invalid-run checks; no new power measurement. |
| Personal installer | Two actual signed-bundle temporary clean / reinstall / foreign-preservation tests; installed app untouched. |
| ZIP / DMG | Rebuilt, extracted / read-only mounted / detached; executable / plist / icon / dylib / license byte parity, nested signature, no debug entitlement, manifest SHA-256. ZIP 1,796,685 bytes, DMG 1,815,040; no notarization at this date. |

## UI and another-app test

During the local run, help / control AX labels, version0.1.8(8), permission / connection instructions and System / Light / Dark were checked. Return activated Done; preferences unchanged. This interaction at~332–341 s is included in resources, not full keyboard / VoiceOver / size / Spaces acceptance.

After the long run, a separate Safari test window loaded scripts/fixtures/text-scroll.html, moved to MacBridge and entered full-screen; the menu changed to Exit Full Screen. Local cap 60 capture advanced. Remove during capture returned ready / off: 674 encoded, 723 callbacks / 1 skipped. Callback and encoded counts differ.

The screenshot tool could not capture Safari on the virtual display. Focus / UI changed after removal, so physical return / full-screen Spaces were not conclusively accepted. Other user Safari tabs were preserved. This verifies the mode transition / active removal, not receiver clarity / all Spaces. Left System / cap 60, tools/capture/display off.

## Thirty-minute local capture

Signed Release processed own moving fixture for 1800 s. passed / restoredDisplays true, final inFlight 0 / peak 2, own test-window return true, thermal maximum 0(nominal), no synthetic system interruption. Time-expiry cleanup worked.

| Measure | Result |
| --- | ---: |
| Encoded | 80560 |
| Received / complete callbacks | 94196 / 80566 |
| Non-complete ignored | 13630 |
| Skipped / invalid | 6 / 0 |
| Encoded / app 1800 s | 44.76 FPS |
| External process span / approximate rate | 1810.9 s / 44.49 FPS |
| Encoder mean / max | 9.09 / 145.43 ms |
| Post 120 s sampling | 1691.0 s |
| App CPU (one core=100) | 18.52% |
| Post-warm-up RSS initial / peak / final | 95.84 / 116.12 / 103.06 MiB |
| First post 120 s five-minute mean RSS | 98.74 MiB |
| Final five-minute mean RSS | 102.75 MiB |
| First five minutes after 600 s, mean RSS | 110.02 MiB |

Footprint, separate from RSS: 115.97 MiB at 120 s, 124.88 at 900 s, 130.97 at 1740 s. External 1810.9 s versus app 1800 includes unseparated startup / shutdown / timer drift. Thus 44.76 is approximate 44–45, below 50–60, not precise capture-span cadence, encoder capacity or Windows FPS.

This passed uninterrupted local capture / encoding and cleanup, not energy / leak / product-memory acceptance. Low cadence without networking does not explain the earlier ACK failure; source / capture / encode contributions were not isolated. Bounds were not raised. RSS variation includes help interaction, not solely capture. The post 600 s window adds context, not predefined matched A / B. Rising footprint remains real despite final RSS; no leak / cache cause was validated or patched.

Method: 1080p / cap 60 / SDR NV12 / hardware-required H.264 / target 12 Mbit / s, SCK queue 3 / encoder 2. No network; encoded bytes counted / discarded, no pixels saved. External 1 Hz sampling, first 120 s excluded. Canvas / early test-package work / help interaction and three footprint calls can affect results. No controlled brightness / background. Test-only `caffeinate -i -w PID -t 1850` ended afterward, without changing screen lock / display sleep / persistent power settings. Raw records / orchestrator: ignored build/mac-only-20261127.

## Reproduce

Run from repo root with no existing virtual display; display tests temporarily affect layout. Do not run display / resource tests concurrently.

```sh
sh scripts/build-macos.sh
swift test --package-path macOS --configuration release
MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release --filter HardwareEncoderTests
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release --filter 'VirtualDisplayLifecycleTests|DisplaySessionTests|DisplayUsageTests'
python3 -B scripts/check-video-stream.py
MACBRIDGE_INSTALL_TEST=1 python3 -B -m unittest discover -s tests -p test_macos_install.py
python3 -B -m unittest discover -s tests -p test_power_summary.py
MACBRIDGE_PAIRING_TEST=1 swift test --package-path macOS --configuration release --filter EasyPairingInteropTests
python3 -B scripts/package-macos.py
```

Interop needs prior dotnet build tests/ReceiverProbeChecks -c Release and native pairing build. C# DLL modes: --video-protocol / --video-listener / --easy-pairing; the last needs MACBRIDGE_PAIRING_LIBRARY pointing at the dylib. Native executable: build/pairing-native/PairingBoundaryChecks.

Historical long command:

```sh
open -n -W -a "$PWD/build/MacBridge.app" --stdout /tmp/macbridge-long.jsonl --stderr /tmp/macbridge-long.stderr --args --validate-capture --fps=60 --duration=1800
```

Current bundle paths are in the development guide. External measure-process.py can sample. First two launches with Desktop output paths failed Launch Services-10810 and were excluded; a 3-second temporary-output launch passed before the independent long run. No verified OS root cause.

Open: repeated no-UI-interaction footprint / Allocations analysis; user-deferred physical sleep / wake / permissions; other apps / Spaces / manual layout; complete keyboard / VoiceOver; controlled long A / B energy / battery; clean-Mac Gatekeeper. Developer ID count was zero November 27; later signing is separate. [Current plan](work-plan.md).
