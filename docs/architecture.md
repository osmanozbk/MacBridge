# Architecture

The Mac owns the extended desktop. Windows receives its video; applications and input remain on the Mac. The scope is one Mac, one paired Windows computer, one virtual display and one local network.

```text
CGVirtualDisplay → ScreenCaptureKit → VideoToolbox H.264
  → pinned mTLS/TCP → Media Foundation → Direct3D 11 / DXGI
```

## Mac sender

`AppDelegate` owns app lifetime and system notifications. `DisplaySession` creates, verifies and removes the virtual display, manages the connection and coordinates cleanup. SwiftUI controls share that session; video frames never enter UI state.

Private `CGVirtualDisplay` selectors are isolated in `VirtualDisplayBridge`. Classes and method signatures are checked at runtime. The macOS 14 build target does not guarantee compatibility with private APIs on every release.

`CaptureExperiment` manages capture lifetime, `CaptureOutput` receives ScreenCaptureKit callbacks, and `HardwareEncoder` owns the hardware-required VideoToolbox session. The fixed profile is 1080p SDR, video-range NV12 / Rec. 709, H.264 Main. There is no audio capture or fallback to capturing the physical screen.

`VideoLink` owns the Network.framework connection and one frame credit. Capture, encoding and networking run off the main actor. A single latest raw surface preserves the final state under backpressure. There are no unbounded frame queues or per-frame UI tasks. [Protocol and bounds](video-stream.md).

## Windows receiver

WPF owns the window and a native child HWND. `ReceiverProbeServer` handles TLS readiness and `VideoReceiver` passes bounded packets to one MTA decoder worker. The native DLL uses Media Foundation, D3D11 NV12 surfaces and a video processor to present into a DXGI swap chain. Pixels do not pass through WPF bitmaps or data binding. Decoder and COM resources are created and released on their owning worker.

F11 switches to a borderless full-window layout; Esc restores the previous window. This does not change the Mac's video profile. Only decoded presentation may be skipped; encoded H.264 dependency frames are not dropped arbitrarily.

## Discovery and pairing

DNS-SD discovery is active while the Mac's Add display sheet is open. First pairing uses the existing local UKEY2 component and explicit code comparison on both devices. Later video connections use the saved identities and pinned mutual TLS. Discovery metadata never authorizes a connection. [Security](security.md), [upstream components](../pairing/README.md).

## Lifetime and settings

Startup authenticates the receiver before creating a virtual display and beginning capture. Failure releases acquired resources. Concurrent stop requests share cleanup; a new session cannot start before cleanup completes.

Disconnect, lock, sleep, inactive session, mirroring or an unsupported display mode stops capture and removes the display. Position-only changes remain connected. The last valid position is saved relative to the display that was main before creation and restored on reconnect when that reference matches. A new virtual display can temporarily become main during creation, so the reference is captured beforehand.

Normal sessions have no total-duration quota. Synthetic diagnostics have explicit deadlines and are separate from normal use. No capture, frame timer, listener or continuous discovery runs on an idle Mac.

English and Turkish resources are selected once per process. Language and appearance settings are separate from media state and device trust. Physical sleep, arbitrary application-window recovery and different GPU/DPI setups require real-device testing.
