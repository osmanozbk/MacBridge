# Interface design history — December 3, 2026

## Latest deep-black adaptation

The user's second concept called for deeper blacks, corner arcs and a more considered background. StudioBackdrop uses a near-black base, two clipped circular surfaces and thin edge highlights; light appearance uses the same composition in neutral tones. Native SwiftUI shapes / gradients only: no bitmap / generated asset, custom shader / blur, animation, timer or drawing loop. This does not imply zero GPU cost; no energy measurement was made.

Brand / subtitle became clearer, the single-monitor / ring medallion more compact with a highlighted edge, typography simpler and status shorter. Native actions use monochrome light / dark tint with system active / disabled behavior. macOS 26+ glass / glassProminent and older bordered fallback remain. Menu panel shares the backdrop / action language. Initial window 440 × 660, minimum 380 × 520 with scrolling; remembered system size is not forcibly reset.

Increased Contrast or Reduced Transparency simplifies the backdrop, and increased contrast strengthens the outer ring. These are source behaviors, not physically tested OS-preference changes. Glass stays in functional controls, not custom content layers.

Signed Release / strict signature passed. Actual light / dark home screenshots, help open / close, appearance and Add display sheet open / close were inspected; appearance restored to System. Main backdrop / title / action / status were visible. This iteration did not separately inspect the new menu backdrop, every size, VoiceOver or OS high-contrast state. No new media / Windows / energy campaign or superficial UI test. Browser work stayed canceled; native media / pairing/queues unchanged.

Read December 3: [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [RadialGradient](https://developer.apple.com/documentation/swiftui/radialgradient), [buttonStyle](https://developer.apple.com/documentation/swiftui/view/buttonstyle(_:)). Apple fetch script failed DNS; official web Markdown was read. RadialGradient is macOS 10.15+; target 14, Xcode / SDK 27.2, Swift 6.4.2 retained. Apple Native App Builder / SwiftUI Pro guidance used.

## Liquid Glass stage

Before the latest backdrop, the December 3 adaptation replaced custom dark gradients with semantic window background, moved display settings / help into standard toolbar and limited glass to primary glassProminent / secondary glass controls. MenuBarExtra supplies its native surface without a second custom glass layer. NativeActionStyle checks macOS 26 availability, falling back to bordered / borderedProminent on 14–25. Older fallback compiled but was not physically run on an older OS. No deployment / SDK / media / pairing/cap-60 change or dependency / timer / animation / blur; system-glass cost was unmeasured.

Sources: [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass), [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [GlassButtonStyle](https://developer.apple.com/documentation/swiftui/glassbuttonstyle), [GlassProminentButtonStyle](https://developer.apple.com/documentation/swiftui/glassprominentbuttonstyle). Full official web text used after DNS fetch failure.

Signed Release / default Swift passed, 37 registered tests with hardware / display opt-in skipped. Light / dark home / toolbar / help / Esc inspected; System restored. Menu's revised button style, Windows transport / energy, every size, VoiceOver / reduced transparency / motion were not newly accepted.

## Earlier concept simplification and daily controls

The user selected a single monochrome SF Symbol monitor and two fine rings instead of laptop / monitor / Wi-Fi illustrations. Static native shapes, no blur / animation / new asset. Signed build and actual home screenshot passed; no media test needed for decoration alone.

Initial implementation combined the second reference's compact single action with the first reference's display / blue-accent language, without fake tabs / device lists. Discovery runs only when Add display opens. Home has one connection action and real selected name / Disconnect while connected. Initial 440 × 600 / minimum 380 × 520 scrolling later became 440 × 660. System / Light / Dark persists. MenuBarExtra window panel exposes status / open / stop / quit, without FPS / counters / test actions.

Daily starts explicitly use frameRate: 60 and ignore preferredStreamFrameRate. Developer / CLI 30 / 60 / local experiments remain. This is a cap, not guaranteed output, and no media queue / ACK deadline grew. DeveloperToolsView / DeveloperStatusMenu require launch environment MACBRIDGE_DEVELOPER_TOOLS=1; normal mode does not construct them. This flag is UI access, not an authorization boundary; mTLS / pins unchanged.

Reference PNGs were not bundled. No frame pixels entered UI state, background scans / runtime packages were added, or CPU / RAM / battery improvement claimed. This Mac design stage did not change Windows protocol. [Menus](https://developer.apple.com/design/human-interface-guidelines/menus), [MenuBarExtraStyle.window](https://developer.apple.com/documentation/swiftui/menubarextrastyle/window) (macOS 13+) and [LinearGradient](https://developer.apple.com/documentation/swiftui/lineargradient) (10.15+) were read December 3 after fetch DNS failure. Native work stayed in SwiftUI rather than a web Image-to-Code prototype.

Signed Release / default 37 tests passed with opt-in skipped. AX showed no daily FPS / tools. Help / Esc / light-dark / device-sheet open-close passed, System restored. System-app menu-icon automation timed out; after user opened it, app AX / screenshot showed ready / Open MacBridge / version / Quit, no diagnostics; Open returned home. Connected-panel Stop, all sizes / large text / VoiceOver were not retested. No permission / trust changes / new stream; user ended their own test. Developer views compile, with focused checks available when re-enabled. Packaging was separate.

## Windows matching design

Minimal dark matte surfaces, blue primary action, standard frame / static monitor; no third-party theme / runtime / shadow / blur / animation. HighContrast switches to system colors; subscription ends on close, without changing OS preference.

Daily UI offers initial pairing or saved-Mac Ready to connect, Stop while listening, refresh and full-screen. Forget remains a normal explicit-confirmation operation. IP / fingerprints / manual trust / TLS / verbose counts / FPS stay hidden and disabled without the developer environment flag; errors do not reveal them. Normal mode also suppresses per-second frame progress while retaining underlying final / error diagnostics.

Video stays in HwndHost / Media Foundation / D3D. Welcome hides native child while preserving its HWND, Receiving reveals it, completion / error / stop hides it. WPF does not overlay native video pixels. Layout tests gained visibility and daily / developer cases. Initial cross-build/CI passed, but screenshot inspection found compact-window text clipping; smaller drawing and scrollable welcome fixed it.

Final Windows CI [47124037566](https://github.com/osmanozbk/MacBridge/actions/runs/47124037566), be3f1fe, passed all steps; earlier [47122730565](https://github.com/osmanozbk/MacBridge/actions/runs/47122730565) passed before visual review. Actual WPF / native-child tests covered daily / developer separation, hidden HWND existence / visibility, Receiving / Completed / Error, F11 / Esc restore of normal / maximized state, full-client video, compact text bounds and reachable developer bottom controls. Temporary synthetic UI fixtures open no user identity / trust / listener, so disabled pairing is expected.

Inspected layout-idle.png, layout-compact.png, layout-error.png, layout-developer.png, layout-pairing-code.png: final compact description complete. RenderTargetBitmap excludes native GPU pixels; not actual GPU / video or physical HighContrast / DPI acceptance. Existing native / protocol / local TLS / pairing CI also passed, without touching the user's running video session.

Microsoft sources read December 3: [Button states](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/controls/button), [WPF / Win32 airspace](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/advanced/technology-regions-overview), [Visibility](https://learn.microsoft.com/en-us/dotnet/api/system.windows.visibility?view=windowsdesktop-10.0). Simple templates preserve hover / focus / pressed / disabled; Hidden retains layout, Collapsed removes developer controls.

## Earlier Mac UI — November 10

A small remaining-usage UI task changed only home / device selection, not media / queues / bitrate / FPS / trust / discovery or continuous-session scope. Native window / brand / connection card, Add display versus Stop in one place, active 30-second test text, then-visible 1080p / 30–60 selector, permission / error / last-result and collapsed virtual-display / local-test / IP / fingerprint tools. Device-empty explanation / hierarchy improved without conflating recording / network permission. System colors / fonts / SF Symbols / GroupBox / buttons / segmented controls, no continuous effect / timer / service / dependency or measured savings.

[Windows HIG](https://developer.apple.com/design/human-interface-guidelines/windows), [GroupBox](https://developer.apple.com/documentation/swiftui/groupbox) read November 10 UTC; target 14 / Xcode 27.2 / Swift 6.4.2 retained. Initial 480 × 620 / minimum 440 × 540, scrolling diagnostics. Signed Release, before / after / empty-sheet screenshots / AX had no primary clipping; close / tools/30→60/saved identity / create / remove passed. Left screen / tools off, cap 60, reopened final app. No new Windows / energy run for presentation-only work; active / error / first-permission / code states, dark / large text / all sizes were not newly accepted. Later design records supersede these old visible controls.
