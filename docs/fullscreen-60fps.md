# Full-screen video and cap-60 profile — 0.1.5

November 7, 2026. The user's Windows screenshot showed a maximized F11 window but only ~860 × 480 video because pairing controls remained visible. This was layout, before any source-resolution issue. The screenshot also confirmed 254 / 254 from the initial ten-second run.

## Changes

F11 hides title / connection / pairing/status, removes outer padding and spans video across all four Grid rows. Esc / F11 restores saved position / size and normal / maximized state. Windowed pairing/diagnostics use an Expander, collapsed for saved peers and when starting video, open for new pairing; connection / start / stop remain accessible. Native rendering preserves 16: 9, with letterboxing on other ratios rather than distorting text. Stop requires returning with Esc; no silent automatic full-screen / shortcut change.

Default profile became 1920 × 1080 / cap 60, with 30 retained for diagnostics / comparison. The historical UI offered both; later daily UI hides this choice. Capture minimum interval, VideoToolbox expected rate / duration, MBV1 field, Windows profile validation, native media type and D3D11 processor all use the selected rate. Only 30 / 60 accepted; reject 120 / bad codec / reserved fields. Old 30 startup remains compatible; old native export remains and the rate-aware export has a distinct name, avoiding mismatched calls with old DLLs. Both apps must update.

Bitrate stayed 12 Mbit / s, one credit, one latest raw surface, access unit≤2 MiB. Slow cycles skip / replace raw content without growing encoded backlog. Credit was not enlarged; real Wi-Fi throughput could be limited. Cap 60 is not fixed 60, energy / clarity / ergonomics acceptance. Startup / driver / fixture / network effects remain included.

## Checks

Five Swift profile / hardware checks passed: 30 / 60 metadata, unsupported rate, real 60 config, AVCC / pause errors. Local signed Mac→hardware H.264→mTLS→.NET: 264 / 264 at cap 60 over 5 s; 145 / 145 at cap 30. Concurrent hardware checks make these unmatched performance samples. Delayed / wrong / stalled ACK, disconnect and wrong ready all cleaned up across seven runs; not real Windows decoding.

CI [42359380637](https://github.com/osmanozbk/MacBridge/actions/runs/42359380637), `1d471f3`, passed MSVC DLL, WPF publish, 30 / 60 boundaries, exports and actual WPF / native child geometry. Normal→F11→Esc and maximized→F11→F11 restored state. Full-screen client / native area 1024 × 768. Windowed 960 × 640 and full-screen screenshots were inspected: collapsed settings / video dominant, full-screen video background fills client. RenderTargetBitmap does not capture actual GPU H.264 pixels. UI tests open no identity / trust / listener.

[0.1.5 artifact](https://github.com/osmanozbk/MacBridge/actions/runs/42359380637/artifacts/13568748474) had six files including native DLL; local build/MacBridge.Receiver-0.1.5-win-x64.zip PE x64 / files / integrity checked. Native source unchanged after CI.

Mac light UI / AX showed 60 selected for local / video; CLI default 60 with explicit --fps=30 retained and option tests passing. Selection uses matching Int tags and locks during transport. Xcode 27.2 / Swift 6.4.2 / .NET 10.0.301 / target 14 retained.

## First physical cap-60 run

User started updated receiver. Signed Mac --stream-paired --seconds=10 --fps=60 to saved 192.168.1.15 sent own fixture. JSON frameRate 60, encoded 398 / ACK 398, passed / restoredDisplay true, stderr empty. ~39.8 ACK / s does not establish fixed 60. User later confirmed full-screen filled the display and Windows 398 / 398. Displayed counts successful Present calls, not optical presentation. No energy / health conclusion. Single-credit / encoder / network / decoder bottleneck was not isolated; [0.1.6 timing](video-timing.md) follows.

Sources read November 7: [ExpectedFrameRate](https://developer.apple.com/documentation/videotoolbox/kvtcompressionpropertykey_expectedframerate) is a hint, [WindowState](https://learn.microsoft.com/en-us/dotnet/api/system.windows.window.windowstate?view=windowsdesktop-10.0), [Grid.RowSpan](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.grid.rowspan?view=windowsdesktop-10.0), [Expander](https://learn.microsoft.com/en-us/dotnet/api/system.windows.controls.expander?view=windowsdesktop-10.0) (no fixed collapsed Height; bounded ScrollViewer), [Picker](https://developer.apple.com/documentation/swiftui/picker), [segmented controls](https://developer.apple.com/design/human-interface-guidelines/segmented-controls).
