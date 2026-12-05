# Technical sources — initial development, November 6, 2026

Historical API / test record. [README](../README.md) describes current features; [packaging](installation-release.md) describes signing. API contracts and device tests support different claims. Target macOS 14; local verification macOS 27.2 / Xcode 27.2, without an older-OS support matrix.

| Source | Decision | Verification limit |
| --- | --- | --- |
| [MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra), [menu-bar HIG](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar) | Small native menu / SF Symbol; also provide a window | Opening / results visually checked |
| [Window](https://developer.apple.com/documentation/swiftui/window) | Single control window / openWindow, macOS 13+ | Observation keeps target 14 |
| [Capture example](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos) | Display-ID filter, complete metadata | Example 15+, selected SDR APIs compiled for 14 and ran locally |
| [Configuration](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration), [queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth) | NV12 / 1080p / queue 3 / audio off | Real 30 / 60-target capture, not HDR / other OS |
| [WWDC22 capture](https://developer.apple.com/videos/play/wwdc2022/10155/) | GPU-backed buffers / lifetime | Avoid copies; no system-wide zero-copy proof |
| [VideoToolbox](https://developer.apple.com/documentation/videotoolbox), [low latency](https://developer.apple.com/videos/play/wwdc2021/10158/) | Direct H.264, frame reordering off | Real / synthetic hardware-required encoding, no optical latency |
| [Require hardware](https://developer.apple.com/documentation/videotoolbox/kvtvideoencoderspecification_requirehardwareacceleratedvideoencoder) | Fail without hardware | Optional UsingHardware query unsupported by this low-latency encoder |
| [CopyProperty](https://developer.apple.com/documentation/videotoolbox/vtsessioncopyproperty(_:key:allocator:valueout:)) | Own / release CF Copy result | Unmanaged.takeRetainedValue |
| [willSleepNotification](https://developer.apple.com/documentation/appkit/nsworkspace/willsleepnotification) | Workspace notification center closes frame admission | Synthetic notification is not physical sleep |
| [Screen changes](https://developer.apple.com/documentation/appkit/nsapplication/didchangescreenparametersnotification) | Event-driven configuration handling | Own display tested at 1280 × 720 |
| [workItem autorelease](https://developer.apple.com/documentation/dispatch/dispatchqueue/autoreleasefrequency/workitem) | Drain media work-item pools | Not a leak guarantee; RSS separately measured |
| [thermalState](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.property) | Low-rate active diagnostic sampling | Not watts / temperature / app energy |
| [WPF](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/overview/) | Windows-only receiver choice | Windows did not yet exist at this initial date |

Official Apple Markdown / DocC was fetched / read, not copied wholesale into the repo; initial network / fetch failures were resolved. Installed SDK headers also supplied buffer lifetime, increasing PTS, synchronous / asynchronous callback and CompleteFrames contracts.

CGVirtualDisplay has no Apple public contract. Runtime classes / selectors / type encodings were inspected and checked by the bridge. [Chromium's own test implementation](https://chromium.googlesource.com/chromium/src/+/HEAD/ui/display/mac/test/virtual_display_util_mac.mm) informed behavior research without importing code / library. Compatibility rests on local 20 cycles / real display tests, not an Apple support promise.

Public CoreGraphics display / configuration and kCGConfigureForAppOnly were checked in the SDK. Bounded transition-only empty configurations refresh stale lists without persistent layout writes. System Settings extended 1080p / removal was visually verified.

Existing Apple Development signing produced an identifier plus Apple chain / CN designated requirement; same-identity rebuild retained permission. TN2206 web access failed, so its current text was not claimed read. No signing private key / certificate was transferred to repo / service.

Initial 13 tests, real 30 / 60, normal UI / Release / signature passed. [Capture](capture-validation.md), [display](virtual-display-validation.md), [stability](stability-validation.md) distinguish evidence, including synthetic sleep, mode change, SIGKILL and mixed 30-minute CPU / RSS. At that date sustained motion / energy / fixed 60 / real-lock cleanup / physical sleep / other crashes / Windows remained open.

Later 17-test lifecycle work passed user lock cleanup / restart but documented unsupported lock-notification / missed-event limits; [lifecycle](session-lifecycle.md). Physical sleep / TCC withdrawal remained unverified. [Pairing](pairing.md) records 0.1.3 Security / SwiftUI / Microsoft decisions; [video](video-stream.md) records 0.1.4 H.264 / HIG / Annex B / MFT / D3D11 decisions. Initial “no Windows / TLS” statements are historical; native Windows code requires actual MSVC verification independently of Mac builds.
