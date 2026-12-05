# Architecture and scope

The virtual extended display and ScreenCaptureKit → hardware H.264 → pinned mTLS → Windows Media Foundation / Direct3D 11 path are implemented and have been tested between real devices. Local discovery, short-code pairing and continuous sessions exist. Long resource / energy comparisons, all system-event cases and receiver quality acceptance remain open. [Current plan](work-plan.md).

## Usage

A second desktop is created on the Mac. The user moves windows onto it, and its image is displayed on the Windows monitor. Windows does not run Mac applications. Input comes from the Mac's keyboard and trackpad.

The initial scope is one Mac, one paired Windows computer, one virtual display and one LAN. Internet access, audio, file / clipboard sharing, Windows input injection, HDR and multiple receivers are out of scope.

## Technology choices

| Responsibility | Choice | Status / limit |
| --- | --- | --- |
| Mac UI | Swift + SwiftUI, MenuBarExtra | Control window, setup / help and saved preferences |
| Virtual monitor | CoreGraphics CGVirtualDisplay | Isolated Objective-C bridge; 20-cycle local test passed |
| Capture | ScreenCaptureKit | Only the session's virtual display ID; permissioned real capture verified |
| Compression | VideoToolbox hardware H.264 | Hardware-required creation and synthetic 30 / 60 profile tests passed |
| Local transport | Network.framework, pinned mTLS / TCP | Single-frame-credit streaming; end-to-end latency acceptance open |
| Windows UI | C# + WPF, .NET | Real launch, video and full screen verified; DPI / accessibility matrix open |
| Windows connection | .NET SslStream | Paired identity validation required |
| Windows decoding / presentation | Media Foundation + Direct3D / DXGI | Native C++ DLL produced real video; GPU use, text quality and long acceptance open |
| Key storage | Keychain / Windows CurrentUser store | Persistent identity and explicit peer trust |
| Language | Foundation string tables / .NET resx | English default, Turkish option; apply on relaunch |

SwiftPM and Info.plist both target macOS 14 because session state uses Observation. The initial macOS 13 skeleton is no longer supported. The real virtual-display test ran in this machine's macOS 27.2 graphical session; it does not verify macOS 14–26 compatibility. Full support depends on platform capture / permission testing.

## Data path

```text
Mac virtual display
  → ScreenCaptureKit image buffer
  → VideoToolbox hardware H.264 encoder
  → bounded send queue
  → authenticated TLS/TCP connection
  → Windows Media Foundation decoder
  → GPU presentation
```

Local experiments count and discard encoder output. Normal video connects the same hardware encoder to a single-credit mTLS link, without file output. Video is sent only after paired mTLS and the receiver's ready response. The UI controls this path but never carries frames. Networking is event-driven. The session owns resources and cancels related work when the connection closes.

`AppDelegate` owns app lifetime, `DisplaySession` owns the virtual-display session, and `StatusMenu` controls it. Private selectors stay in `VirtualDisplayBridge`; classes are found dynamically and method ABI signatures are checked. These checks do not guarantee private-API compatibility. `CaptureExperiment` manages streaming lifetime, `CaptureOutput` handles framework callbacks, and `HardwareEncoder` owns VideoToolbox. `EncodingStatistics` keeps bounded counters / timing summaries. `ReceiverProbe` is the Mac developer connection test; Windows `ReceiverProbeServer` serves both timed TLS diagnostics and normal video. `VideoLink` and `VideoReceiver` implement video startup and decoder-input acknowledgement.

`L10n` resolves text through the selected platform resource bundle. Language selection is fixed for the process lifetime. It is not part of video state, transport or device identity. [Localization](localization.md).

## Lifecycle

Local display lifecycle: idle → create → verify readiness → extended desktop → remove → idle. Transitions use bounded retries; there is no idle polling. A stale display list is refreshed through an empty public CoreGraphics configuration transaction. Arrangement is app-lifetime only, not saved permanently.

Normal streaming: idle → pairing/authentication → create display → capture / encode → stream → stop → idle. A local developer experiment does not change normal authorization requirements.

Pairing does not need a virtual display. If any startup stage fails, acquired resources are released. Shutdown uses one shared cleanup task: concurrent callers await it, and no new display / capture starts before cleanup completes.

A disconnect stops capture, drains the encoder, clears the connection / queues and removes the display. macOS window recovery to a visible screen requires testing; arbitrary apps' window positions are not guaranteed to recover. Crashes / restarts require separate checks.

## Deliberate limits

- CGVirtualDisplay belongs to Apple but is not a supported public API. It remains a main compatibility risk. App Store distribution is not currently targeted.
- TLS / TCP is simple, but retransmission after packet loss can increase latency. QUIC / UDP is not added to the first version; transport changes require measurement.
- H.264 can produce text / fine-color-edge artifacts. Test real terminal / editor content. Retina scaling increases the pixel workload.
- Real Windows hardware decoding / GPU presentation must be measured before claiming the entire cost moves to Windows. The Mac still renders its second desktop.

## Local media experiment

`DisplaySession` checks the virtual display ID against its own bridge. `CaptureExperiment` rejects main / empty display IDs and requires an exact match in ScreenCaptureKit's shareable display list. A wrong or missing display does not fall back to the main screen. Audio is disabled.

Capture requests NV12 video-range, SDR / Rec. 709 at 1920 × 1080. SCK queueDepth is 3 and the encoder allows at most 2 in-flight frames. VideoToolbox retains buffers as needed. The app does not edit pixels or copy them into UI state. At capacity, new raw frames are not encoded. Local experiments keep no pending raw slot. In video mode, a full credit holds only the newest raw surface; only that surface is encoded when credit becomes available.

Capture / encode callbacks run on one serial mediaQueue. Synchronous VideoToolbox startup / shutdown runs there too. Capture callbacks create no extra Task. A returned network credit schedules at most one continuation if a raw surface is pending. The queue's `.workItem` autorelease policy releases temporary Objective-C objects after each framework callback; it does not add another frame queue. The encoder session lock and separate counter lock protect shutdown against synchronous / asynchronous completion. Mutable fields in `@unchecked Sendable` media classes are protected by these locks; the annotation itself is not a thread-safety guarantee.

The UI receives counter summaries once a second only during an active experiment. A normal local experiment stops after 30 seconds. Sleep, display sleep and inactive-session notifications synchronously gate new frames under the lock, then run shared asynchronous cleanup. Already queued callbacks cannot restart encoding after the gate closes. A missing, mirrored or non-1080p virtual display stops the session via display-change events rather than polling. Process-local sleep notification and virtual-mode changes were tested; physical sleep / wake remains open. The first long-run lock shutdown issue is in the historical [stability record](stability-validation.md). Later real lock checks are distinguished in the [lifecycle record](session-lifecycle.md); instant shutdown across all OS releases is not guaranteed.

The control window is a SwiftUI Window scene; the menu bar shares its session. Developer results appear only in explicitly enabled tools. Completion state is set only when a stream / encoder actually existed; permission / startup failures are shown separately. Results reset on app restart.

`--validate-capture` explicitly starts developer validation. `DiagnosticPatternView` creates an app-owned moving window on the virtual screen. `CaptureValidationRun` uses normal DisplaySession / CaptureExperiment code, runs for 30 seconds by default or at most 1800 seconds explicitly, then checks restoration of the initial display set. An early normal stop is not completion. Optional interruption modes test cleanup through notifications or changes to the app's own virtual mode. Only numeric JSON goes to stdout. Without the flag, no test window, animation or validation task is created.

The 0.1.4 wire contract, MSVC requirements and verification limits are in [video-stream.md](video-stream.md).
