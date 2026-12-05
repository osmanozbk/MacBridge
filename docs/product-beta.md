# Product work before installation — December 3, 2026

The user initially deferred installation / general distribution. This stage covered daily UI, first connection, error / status wording and existing acceptance. No codec, automatic reconnect, cloud, telemetry, updater or runtime was added. Low Mac CPU / memory / energy remains primary; 50–60 FPS is sufficient. Later packaging is tracked separately in [release status](installation-release.md).

## Implemented experience

- One Mac connection card for ready / permission-required / busy / connected / local-test states. The connected device name is session presentation, not authentication. Manual-IP connections do not show a stale device name.
- Dismissible first-use hint and three-step help. With permission ready, Add display closes help before opening device selection. It is disabled during active streaming / tests/transitions.
- Selection distinguishes saved receivers, new devices awaiting code approval and devices needing pairing. Keychain is not read inside view body for list labels. Existing pin checks / video mTLS remain; closing selection cancels discovery.
- Windows daily actions: Ready to connect, Pair with Mac and Stop. IP / TLS / fingerprints / frame timing were moved into normally hidden connection diagnostics. F11 enters full-screen, Esc leaves it.
- Low-frequency progress carries listening / receiving / completed / error state directly, without parsing translated errors. Completion / error exits full-screen to expose status; errors reveal details. Results remain selectable / copyable.

No frames entered UI state; no timer, polling, per-frame Task or continuous animation was added. Network deadlines, single credit, encoder bounds, codec and bitrate stayed unchanged. No CPU / battery saving is claimed. Windows retained native controls / native video child without a custom template / theme engine.

## Sources and decisions

Xcode 27.2 (27B52), Swift 6.4.2 and macOS 14 target remained. Apple Native App Builder and SwiftUI Pro guidance was used. An Apple fetch script failed DNS; full official Markdown was read through the web path on December 3:

- [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding): brief, contextual, optional and revisitable help; primary action stays accessible.
- [DisclosureGroup](https://developer.apple.com/documentation/swiftui/disclosuregroup): secondary expandable content, macOS 11+, compiled at target 14.
- [WPF control performance](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/advanced/optimizing-performance-controls): avoid unnecessary templates / visual trees, preserve existing system controls / native video.

Microsoft Fluent / ThemeMode guidance described experimental status; no theme API or warning suppression was added at this stage.

## Verification

Signed Mac Release passed, with 37 registered Swift tests (opt-in hardware / display skipped). Windows cross-build had zero warnings / errors; this alone is not real WPF / GPU acceptance.

Eight signed local video scenarios passed (`build/video-check-ra5r7qzv`): normal 30 / 60, static, delayed / wrong / missing ACK, disconnect and wrong ready, including cleanup. Local mTLS listener checks covered listening state, decoder-root-error / details, error state, cancellation, socket cleanup and port reuse. Neither is a real Windows GPU test.

Mac light / dark home / help were inspected. Help opened device selection; saved MacBridge-OSMAN connected without new trust / code. Connected card showed its name / stop, FPS control disabled; active help Add display was disabled. Stop restored controls; appearance returned to System. The mostly static session was 16 s / 28 encoded / 28 Windows ACKs; removal / local-start became disabled and Esc closed help. This is not a new motion / energy benchmark.

Windows CI [47097997454](https://github.com/osmanozbk/MacBridge/actions/runs/47097997454), source `a8fea2e`, passed native / WPF publish, packet / timing boundaries, localhost mTLS state / error / cancel, initial pairing/interop/DNS-SD, exports and invalid-window rejection. Earlier UI CI [47097318794](https://github.com/osmanozbk/MacBridge/actions/runs/47097318794) also passed.

Actual WPF / native-child geometry checks showed video occupying most of the window and all client pixels in full-screen; F11 / Esc restored normal / maximized state. At minimum 480 × 520, expanded diagnostics kept bottom controls in bounds and daily actions visible. Synthetic Completed / Error progress restored frame / status and revealed diagnostics on error. These are UI regressions, not actual GPU / network-loss tests.

CI `layout-windowed.png`, `layout-compact.png`, `layout-error.png` were inspected without primary text / action overlap. RenderTargetBitmap captures layout, not GPU video pixels. Disabled connection controls are expected in fixtures without identities / listeners.

Short-code prompts, permission-denied UI, complete VoiceOver / high contrast / DPI / all sizes were not accepted by these checks. The subsequent [30-minute run](wifi-long-validation-20261203.md) completed, but automatic full-screen exit was not independently confirmed.

## Deferred broader acceptance

The user chose personal evaluation instead of another long campaign. Uncompleted items are not marked passed: 20 real connection cycles and the earlier desktop ACK failure; controlled full-pipeline resource / battery comparisons; physical sleep / permissions / Spaces; real Windows DPI / text / GPU checks; restart / forget / reject / cancel trust persistence. The Wi-Fi 30-minute 85514 / 85514 run averaged 47.5 FPS, below target.

This is not a general beta / production-ready declaration. [Current plan](work-plan.md), [daily use](personal-use.md). Packaging / signing / clean-device distribution and updates were outside this particular stage; later work has its own records.
