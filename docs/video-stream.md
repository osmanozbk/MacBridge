# First video transport — 0.1.4

Historical November 6–7, 2026 implementation: Mac ScreenCaptureKit → hardware-required VideoToolbox H.264 → mutual TLS, Windows bounded parser → Media Foundation → Direct3D 11 native window. Initial profile 1920 × 1080, SDR / Rec. 709 video-range, cap 30, target 12 Mbit / s, audio off, 30-second experiment. Later [cap-60 / full-screen](fullscreen-60fps.md) and [continuous-session](continuous-session.md) changes supersede old rate / duration / timestamp limits below.

## Initial flow

Reuse 0.1.3 trust. Windows Start video receiver is distinct from fixed-response TLS diagnostics. Mac entered private IPv4 and started a 30-second send. Mac authenticates with its saved identity and verifies Windows; only after decoder / profile readiness does virtual display / capture start. Existing own virtual display can supply content. Stop / end removes it; never automatic reconnect.

Windows presents in native child area with retained F11 / Esc. Counters update at most once per second; completion clears the area; device / GPU / decoder errors are explicit. Requires hardware D3D11 / NV12 DXGI surfaces, no WARP / CPU bitmap / software renderer fallback. Configuration alone does not measure actual GPU decode utilization; real picture / color / clarity / Video Decode load need checks.

Native source uses Microsoft SDK / MSVC only, static CRT, no extra runtime package. Source needs .NET 10 x64, Desktop development with C++ and Windows SDK; dotnet run invokes vswhere-selected MSBuild. Full Windows CI artifacts avoid compiler installation, but historical packages needed .NET Desktop Runtime. The then-manual Actions job had read-only permissions, ten-minute timeout / seven-day artifacts, no signing secrets / self-hosted key runner. Current packaging / PR triggers are documented separately. A Mac cross-build does not generate / validate the native Windows DLL.

```powershell
git pull --ff-only
dotnet run --project windows/MacBridge.Receiver.csproj -c Release
```

## Initial wire contract

Big-endian fields inside the same authenticated mTLS connection; no custom cryptography. [Trust / resumption rules](pairing.md).

- 16-byte startup: MBV1, uint16 width 1920 / height 1080, uint8 FPS30, uint8 codec 1(Annex B H.264), six zero reserved bytes. Other profiles initially rejected; 30 / 60 support came later.
- Receiver returns four-byte MBV1 only after decoder ready. Mac additionally requires successful certificate validation before capture.
- Access unit header 32 bytes: MBF1, uint32 body length, uint64 zero-based sequence, uint64 microseconds relative to first frame, uint8 key flag 0 / 1, seven zero reserved bytes. Body 5 bytes–2 MiB; first timestamp 0, subsequent strictly increasing. Original maximum 120 million microseconds was later fixed to safe Int64.max/10; see continuous-session history.
- Annex B NALs use four-byte start codes. Mac converts VideoToolbox four-byte AVCC lengths and prepends SPS / PPS to each IDR. Receiver bounds NAL count 1024 and rejects unsupported types, missing SPS / PPS / IDR, bad reserved / order / time / truncation. Validate length before allocating body.
- MBA1 + uint64 sequence is a 12-byte ACK after processing decoder input, not physical presentation / optical latency proof.
- EOF is clean only at frame boundaries; partial header / body fails. Initial experiment had no continuous session / reconnect / format switch.

## Resource ownership and stopping

One credit reserves at most one frame being encoded / awaiting ACK. While full, a single latest raw CVPixelBuffer replaces an older pending surface. ACK release schedules at most one media job only if that slot is occupied, preserving final static changes. Encoded dependency frames are not arbitrarily discarded and sequence has no holes; no unbounded socket backlog. Access-unit / conversion copies are bounded at 2 MiB, not a total SCK / VT / OS / GPU memory budget.

First ACK deadline 2 s for decoder warm-up, later 250 ms. One rescheduled DispatchSourceTimer, no per-frame Task / network polling. These were engineering bounds, not accepted final Windows / Wi-Fi tuning or an implemented 100 ms proposal.

Windows uses one reader and one MTA decoder thread with two-slot bounded channel; a compliant single-credit sender normally does not queue several frames. Queue age>250 ms closes. COM / MF / D3D created / released on decoder thread. Pixels do not enter WPF binding / WriteableBitmap / Dispatcher; NV12 video processor outputs BGRA swap chain. Only already-decoded presentation can be skipped, not encoded dependencies.

Lock / sleep / display events synchronously close capture admission / connection. Network / decoder failures reach shared cleanup through existing ≤1-second active monitor. Timed normal completion waits for last ACK; user / system stop does not. Initial Windows startup 5 s, video35 s and listener 15 minutes / 16 attempts were later separated from daily sessions. No absolute timeout guarantee for a blocked OS driver API.

Initial deferred scope: continuous use, automatic bitrate, cap 60, minimize / occlusion suspension, reconnect, cross-developer-process pairing cancellation, physical sleep and energy. Later evidence is dated separately; synthetic fixture CPU includes rendering.

## Verification history

.NET framing passed fragmented / partial EOF / size / order / time / reserved / SPS / PPS / IDR. Mac Release and Windows cross-build passed. First native CI used obsolete default v100 and failed; script selected installed VS 2022 / v143 or VS 2026 / v145. Revision ff198d0 then passed parser / MSVC / WPF / load / invalid-window checks, not GPU acceptance.

Signed local real encoder→mTLS→.NET five seconds: 142 / 142. Wrong ACK / stall / disconnect / wrong ready failed as expected, all five removed displays; wrong ready encoded zero. Mac opt-in media / display: 23 tests/8 suites, hardware 30 / 60, malformed AVCC / negative time / 20 display cycles / restart after mirroring. Initial isBusy reopened before outer cleanup; moved release to completed cleanup and full run passed. No performance comparison from those counts.

Pairing edits are disabled during connection / streaming on Mac and while listener active on Windows. Separate CLI processes are not a production multi-session model. Latest-raw-slot follow-up: normal five seconds 144 / 144; 80 ms ACK delay over four seconds 46 / 46; wrong / stalled / disconnect / ready failures cleaned all six. Four hardware / pause / AVCC checks reran. TCP_NODELAY enabled both ends to avoid Nagle delays on small ACKs.

Sources read November 6–7: [H.264 parameter sets](https://developer.apple.com/documentation/coremedia/cmvideoformatdescriptiongeth264parametersetatindex(_:parametersetindex:parametersetpointerout:parametersetsizeout:parametersetcountout:nalunitheaderlengthout:)) (pointer lifetime tied to format description; bounded copy within callback), [Microsoft decoder](https://learn.microsoft.com/en-us/windows/win32/medfound/h-264-video-decoder) (Annex B / SPS / PPS / input-before-output / stream change), [D3D11 decoding](https://learn.microsoft.com/en-us/windows/win32/medfound/supporting-direct3d-11-video-decoding-in-media-foundation), [D3D manager](https://learn.microsoft.com/en-us/windows/win32/medfound/mft-message-set-d3d-manager), [ProcessOutput](https://learn.microsoft.com/en-us/windows/win32/api/mftransform/nf-mftransform-imftransform-processoutput) (ComPtr releases samples / events on failure / format change; bounded output loop), [AVDecVideoAcceleration_H264](https://learn.microsoft.com/en-us/windows/win32/codecapi/avdecvideoacceleration-h264-property) (not effective for this IMFTransform path, not hardware proof), [TCP noDelay](https://developer.apple.com/documentation/network/nwprotocoltcp/options/nodelay) (macOS 10.14+), [Button](https://developer.apple.com/documentation/swiftui/button), [Buttons HIG](https://developer.apple.com/design/human-interface-guidelines/buttons). Target macOS 14 / SDK retained.

## Packaged build and first real image — November 7

Windows CI [42286955797](https://github.com/osmanozbk/MacBridge/actions/runs/42286955797),4527d4c, passed parser / MSVC / WPF / load / invalid-window. [Artifact](https://github.com/osmanozbk/MacBridge/actions/runs/42286955797/artifacts/13537593494) contained six files, seven-day retention, separate Desktop Runtime required. Local build/MacBridge.Receiver-0.1.4-win-x64.zip checked files / PE x64 / integrity; native code unchanged afterward. Mac saved-pair / video / invalid-IPv4 / display-off UI inspected through AX / screenshot, signature passed. Physical color / clarity / GPU / full-screen remained separate.

After user receiver readiness, signed --stream-paired --seconds=10 to 192.168.1.15: 54433 sent only an app-owned moving fixture on a new virtual display, not the physical screen / user windows. passed=true, encoded 254 / ACK 254, restoredDisplay=true, empty stderr. User confirmed seeing black background / moving white bar / MacBridge text: first real network / mTLS / H.264 / native presentation acceptance. Displayed count was initially not supplied; a later screenshot in the full-screen record confirmed 254 / 254. ACK itself is not displayed / physical refresh count.

Display removed afterward. No fixed 30, optical latency, sustained stability, text / color, power / battery or GPU-utilization acceptance. Windows GPU / OS / driver and execution method were not inferred. [0.1.5](fullscreen-60fps.md) added30 / 60 / default 60 / full-client geometry without changing identity / body / ACK framing.
