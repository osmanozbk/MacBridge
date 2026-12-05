# Six-step plan — historical record

Written November 6, 2026; updated through later stages. Since November 27, [work-plan.md](work-plan.md) is authoritative for current priorities; old unchecked boxes here are not a current defect list. See [roadmap](roadmap.md) and [stability](stability-validation.md).

On November 7 the user accepted 50–60 FPS for this stage, prioritizing Mac CPU, memory and energy over fixed 60 or larger queues. This is a preference, not a claim that every run reached 50. Start with [resource measurements](mac-resource-validation.md), then [easy pairing](easy-pairing.md). Sustained energy / stable-memory acceptance remains open.

## 1. Lock and session lifecycle

Completed: real user lock releases capture / encoder / display on this Mac; no automatic restart; explicit user actions recheck permissions; automated startup / shutdown, independent-blocker and repeated-stop tests. Real Windows streaming resumed only after explicit Connect in the same Mac process, with 80 / 80 ACKs. [Evidence](session-lifecycle.md).

Open: physical sleep / wake, display sleep, session changes and recording-permission withdrawal. Synthetic notification tests alone do not establish real lock behavior.

## 2. Measure Mac performance correctly

Completed: short samples of idle / display / static / motion; same-text three-stage CPU / RSS / footprint / shared-WindowServer comparison; detailed 1683 / 1683 at 55.93 FPS; target-rate sample 1693 / 1693 at 56.21 FPS, ~14.54% one-core CPU over 20 seconds and RSS peak 105.55 MiB. Short estimated CPU / GPU / ANE power / UTC matching worked but did not isolate additional energy. [Three stages](three-stage-resource-validation.md), [timing](video-timing.md), [resources](mac-resource-validation.md), [energy](energy-validation.md).

Open: matched warm-up / duration / repeats, sustained motion, controlled power / battery comparisons, and reproduction of the earlier unexplained 190-frame / 6.3 FPS condition.

## 3. Optimize demonstrated hot paths

Completed: fixed text removed from per-frame fixture drawing; separate Allocations profile copy; short TextEdit CPU / RSS and one footprint sample; static synthetic work reduction; local metadata conversion narrowed to one status read. [Fixture](optimization-validation.md), [metadata](local-metadata-optimization.md).

Open: repeated same-content footprint / trend / system-energy comparisons and clarity / cost balance at 50–60. Fixed-60 tuning was deferred. Do not add layers or optimizations without evidence.

## 4. Mac usage

Completed: an empty TextEdit window moved to the virtual display and returned after removal; public API placement / resolution / mirroring checks; repeated / idempotent create / remove and restart after configuration failure. [Usage evidence](usage-validation.md).

Open: other apps, full-screen / Spaces and manual System Settings changes during capture.

## 5. Windows receiver

The user started Windows work November 6. Completed: simple .NET / WPF skeleton, source setup, Mac win-x64 cross-build, user-verified real launch / F11 / Esc; timed pinned TLS and local correct / wrong-pin tests; real Mac→Wi-Fi laptop TLS; persistent mutual authentication and rejection tests; native discovery and two-screen code approval; real automatic video connection and code-free reconnect within the same session; bounded H.264 transport and Media Foundation / Direct3D 11 presentation; native Windows build and first visible 10-second / 254-ACK run. [Windows guide](../windows/README.md), [pairing](pairing.md), [easy pairing](easy-pairing.md), [video](video-stream.md).

Open at this stage: DPI / high contrast / window variants, restart trust persistence and forget / rejection behavior, real GPU measurements, text / color / latency and wider disconnection / resource acceptance. Cross-building is not Windows execution.

## 6. Daily use and distribution

Completed progressively:

- Continuous sessions separated from timed developer tests.
- Ethernet desktop explicit stop at 45 s: Windows 1919 / 1919, drained queue / display removed; code-free reconnect and button stop at second 41.
- The 120-second timestamp limit fixed through Mac / C# / native decoder, with overflow / boundary tests and Windows CI.
- Updated 180-second run: user confirmed 8490 / 8490. Static 60-second run: Mac 69 / 69 and CPU sample 1.175%. [Continuous-session record](continuous-session.md).
- Real Windows Stop and Ethernet disconnect clean up Mac capture / display; no automatic restart after cable restoration, explicit code-free reconnect. [Disconnect record](disconnection-validation.md).
- Mac 0.1.8 help, preferences, icon, personal installation and DMG / ZIP packaging. Later Developer ID / notarization and self-contained Windows installers are tracked in [release packaging](installation-release.md); Windows is unsigned.
- Chat linked to the MacBridge workspace on November 11 without creating a new chat.

Sustained memory / resource budgets, the isolated 54-second ACK timeout, desktop animation cadence and clean-device distribution checks were not closed by these steps. Later [Mac-only](mac-only-validation.md) and [30-minute Wi-Fi](wifi-long-validation-20261203.md) evidence is separate. The user subsequently chose personal evaluation instead of a full acceptance campaign.
