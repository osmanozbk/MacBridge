# Personal-use plan

## Current direction

On December 3, 2026 the user stopped the long acceptance campaign and chose daily personal evaluation. Unperformed checks remain unperformed, but are not prerequisites for trying this preview. Packaging subsequently added Developer ID / notarization and self-contained Windows Setup / ZIP; see [release status](installation-release.md).

The browser / WebRTC experiment was canceled after unstable connections and the user's impression of increased Mac warmth. There was no controlled energy comparison. Active product: native Mac sender + Windows receiver. Canceled work is archived on `codex/browser-receiver-experiment`; native rollback checkpoint `checkpoint/native-before-browser-20261203` (`d7caf5b`). Do not resume browser work without a new request.

Use daily connection, short-code pairing, extended desktop, full-screen and disconnect as implemented. Do not add features, refactors, services or larger queues / timeouts to force 60 FPS. Low Mac battery / CPU / memory cost remains primary. Normal streaming is capped at 60 without an FPS selector / label; diagnostics remain available but hidden. [Usage](personal-use.md).

The compact Mac window / menu panel and matching dark Windows design follow the user's references. Daily / developer visibility and full-screen checks passed in CI; the user described actual use as smooth without problems. This is subjective feedback, not measured latency / power acceptance. [Design](ui-refresh.md).

The [30-minute Wi-Fi laptop run](wifi-long-validation-20261203.md) completed 85514 / 85514 with cleanup, averaging 47.5 FPS, slightly below 50–60. It does not guarantee battery life or general hardware compatibility.

During personal use, note concrete freeze / disconnect circumstances and Windows diagnostics; measure any bothersome heat / battery / memory / text issue in that workload. Record sleep / permissions / re-pairing/monitor problems as encountered. No new 20-cycle, controlled long-energy, comprehensive DPI / VoiceOver / GPU / clarity / latency / trust campaign is required this round. Reopen relevant acceptance work before broader product claims.

## Work without Windows — deferred checklist and existing evidence

| Area | Evidence / remaining scope |
| --- | --- |
| Documentation | This plan is current; the six-step plan / roadmap retain historical status. |
| Mac Release / default tests | Passed again November 27; opt-in hardware / display / interop checks are separate. |
| Hardware H.264 | Five separate checks passed: 30 / 60, invalid input, pause, Annex B and metadata. |
| Display / synthetic lifecycle | Ten checks passed including 20 create / remove cycles; these are not network connection cycles. |
| Local mTLS / video failures | Eight localhost scenarios passed; not real Windows GPU / network acceptance. |
| Installation / packages | Two temporary signed-bundle installation checks and ZIP / read-only DMG signature / file / manifest parity passed; those historical checks alone were not notarization. |
| Local 30-minute motion | 1800 s with CPU / RSS, three footprint samples, thermal / encoder bounds and display cleanup. [Record](mac-only-validation.md); not Windows / system-battery acceptance. |
| Footprint trend | 116→131 MiB in that run; UI / Canvas / encoder effects were not isolated. A clean repeat / retained-allocation profile remains open. |
| Pairing interoperability | Native 20 temporary sessions, C# boundaries and Swift–C# interop passed without writing permanent device trust. |
| Physical sleep / wake / display sleep / session change | Requires user participation; deferred November 27. Synthetic events are insufficient. |
| Recording / local-network denial / regrant | Requires the user's macOS security UI; deferred, not changed automatically. |
| Other apps / Spaces / manual layout | Safari was moved / filled and removal during capture tried. Physical return / Spaces / System Settings changes need separate verification. |
| Keyboard / VoiceOver | December 3 help→device selection and Esc passed; complete focus traversal / VoiceOver remains open. AX labels alone are insufficient. |
| Local A / B energy | Needs stable brightness / power / background and longer balanced repeats; current short samples are insufficient. User handles powermetrics authentication. |
| Mac distribution | Developer ID / notarization is now available; another clean Mac's Gatekeeper / first-run check remains distinct. |

## Work requiring real Windows

1. **Full pipeline cost:** app-off / display / local encoding / transport with matched content, warm-up, duration / repeats and separate unplugged battery comparison; define final budgets afterward.
2. **Sustained stability:** December 3 Wi-Fi completed 1800 s / 85514 received / displayed, footprint 120.88→119.58→121.56 MiB, 47.5 FPS. Windows memory trend and 20 same-process connection cycles were not measured. The earlier Ethernet desktop failure is on different hardware and remains unexplained. [Earlier record](windows-validation-20261127.md).
3. **ACK / cadence:** reproduce the isolated 54-second timeout and variable 6–47 FPS using equal content; separate capture / encoder / network / decoder / ACK. A successful later run is not a root-cause fix.
4. **Image acceptance:** text / scrolling / color range / clarity / real GPU decoding and measured end-to-end latency. Unsynchronized clocks do not measure it.
5. **Receiver UI:** DPI, high contrast, resizing, F11 / Esc and monitor / GPU changes. CI geometry does not replace a user's device.
6. **Trust persistence:** app / OS restarts, reject old identities after forgetting, rejection / cancel / wrong-code and discovery on another network / device. Involve the user before deleting existing trust.
7. **System events during transport:** repeat physical Mac sleep / permission tests with the receiver, and verify no automatic streaming after lock / disconnect.
8. **Clean Windows installation:** no source / SDK / C++ tools; check bundled runtime / DLLs, firewall prompt, launch / uninstall / version on a clean device. Existing CI packaging / install tests do not cover every real desktop.

## Scope and evidence

Browser receivers, audio, 4K / HDR / HEVC, internet access, multiple receivers and automatic updates are outside scope. No new runtime, cloud or telemetry.

Read [30-minute Wi-Fi](wifi-long-validation-20261203.md), [six-minute laptop](wifi-laptop-validation-20261203.md), [Mac-only validation](mac-only-validation.md), [continuous sessions](continuous-session.md), [energy limitations](energy-validation.md), [six-step history](next-steps.md) and [roadmap history](roadmap.md) as dated evidence, not interchangeable acceptance results.
