# Local capture metadata optimization — November 11, 2026

## Change and limits

Signed Release ScreenCaptureKit→hardware VideoToolbox H.264 was profiled without Windows. Reading frame status no longer conditionally bridges the entire metadata array / dictionary to Swift collections; Foundation reads only status from the same CoreMedia collection. No pixel copies, encoder / profile / queue / FPS / network / ACK changes, dependencies or per-frame tasks.

This simplifies a hot path; total CPU, retained RAM and battery savings were **not** established. Short CPU runs varied in work / cadence, so no favorable run was selected as a savings claim. Real Windows / text-quality acceptance was not performed.

M4 Air / 16 GiB / macOS 27.2, Xcode 27.2 / Swift 6.4.2, target 14; 1080p / cap 60 / SDR NV12 / hardware-required H.264 / moving bar. App CPU includes drawing. AC / 80% not charging was observed, but power / brightness / work were uncontrolled; no energy measurement.

Separate MacBridge-Profile.app used get-task-allow without changing normal app signing / entitlements. 75-second runs attached Time Profiler 12 s, then separately Allocations 10 s; profiler runs are excluded from CPU / RSS comparison.

| Time Profiler, 12 s | Before | After |
| --- | ---: | ---: |
| Total sample weight | 2142 ms | 2423 ms |
| Stacks involving CaptureOutput.process | 56 ms | 44 ms |
| Whole-collection conditional bridge there | 24 ms | not sampled |

Nested weights must not be added or converted into app-wide savings. Not sampled is not zero CPU everywhere. swift_dynamicCast in capture stacks fell 25→4 ms; other Foundation calls may remain. Claim is limited to removing the collection bridge.

Allocations filter: Call Trees→Created & Destroyed→Involves Symbol: CaptureOutput.process. Before 1023.88 KB / 8782 temporary allocations; after 1.14 MB / 8065 (UI units preserved). Encoder pthread / VT allocations rose; total temporary bytes did not demonstrably fall. Earlier callback 1023.88 KB / HardwareEncoder 576.62 KB versus both rounded 1.14 MB afterward; not a precise per-frame percentage. An initial after-trace overlapped process exit and was excluded. A 40-second repeat collected a complete 10-second trace, ended “Reached specified time limit,” encoded 2089 with final inFlight 0 / restored display.

## Unprofiled samples

Fresh 45-second cap 60 processes. Initial discovery sampled 20 s after~10 s; new / old / new repeats started identical 20-second sampling 5 s after first progress. No compiler / xctrace during CPU windows; Instruments showed an old trace. Order / background were not controlled / randomized.

| Run | CPU (100%=one core) | Peak sampled RSS MiB | Encoded in 45 s | Skipped |
| --- | ---: | ---: | ---: | ---: |
| Old initial | 20.238 | 106.08 | 2552 | 2 |
| New 1 | 18.491 | 104.17 | 2388 | 1 |
| Old 2 | 14.842 | 102.34 | 2436 | 2 |
| New 2 | 14.940 | 100.34 | 1785 | 0 |

All completed, passed / restoredDisplays true, final inFlight 0. Unequal work prevents performance acceptance. Last new run had 1785 complete / 2201 received / 416 ignored; no FPS improvement claimed. RSS is not footprint / system memory / leak acceptance.

## Verification and sources

Five hardware tests passed 30 / 60, invalid dimensions / timestamps, repeated shutdown, synchronous pause, Annex B and real CMSampleBuffer metadata: missing / wrong status not encoded; unknown numeric / idle skipped; complete encoded; blank closes admission and subsequent processing; final encoder queue empty.

Normal 36 registered tests passed with hardware / display opt-in skipped; hardware checks ran separately. Eight local media / failure scenarios passed 30 / 60 / static / delayed / wrong / missing ACK / disconnect / wrong ready, all restoring displays (`build/video-check-kb5romit`). Local .NET is not Windows GPU. Profile / baseline copies removed; normal get-task-allow=false and deep strict signature verified. Instruments closed, no capture left active. Raw trace / XML / JSON stayed ignored because process environments can contain private data.

Read November 11 UTC: [CMSampleBuffer attachments](https://developer.apple.com/documentation/coremedia/cmsamplebuffergetsampleattachmentsarray(_:createifnecessary:)) returns immutable CFArray containing mutable attachment dictionaries, briefly read / not retained; [SCStreamFrameInfo](https://developer.apple.com/documentation/screencapturekit/scstreamframeinfo) defines status.rawValue; archived [toll-free bridging](https://developer.apple.com/library/archive/documentation/General/Conceptual/CocoaEncyclopedia/Toll-FreeBridgin/Toll-FreeBridgin.html) documents CFArray / NSArray and CFDictionary / NSDictionary without replacing modern contracts. SDK / target unchanged.

Local evidence: build/local-capture-cpu-20261111.trace, local-capture-cpu-after-20261111.trace, related *-profile.xml, local-capture-allocations-20261111.trace, local-capture-allocations-after-repeat-20261111.trace, local-metadata-{after 1, before 2, after 2}*, local-profile-*. Next: controlled equal-content repeats / footprint and real Windows checks when available.
