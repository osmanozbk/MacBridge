# First profile-driven optimization — November 6, 2026

This was the first small change in step 3. Usage limits ruled out a long run. Only the developer animation fixture changed; the normal media path did not.

An 8-second, 1 ms `sample` trace of signed Release capture showed the fixed DiagnosticPatternView title going through GraphicsContext.draw and text / localization resolution inside the Canvas callback. There were 107 nested callback samples, including 66 under text drawing. These are stack counts, not CPU percentages; waiting-thread samples prevent interpreting a share of total CPU. Allocations were not measured.

The title moved to a separate native SwiftUI Text overlay outside the TimelineView Canvas renderer. The moving bar and timing stayed the same. This removes repeated resolution of unchanged text without a cache, Task, package or production service. The profile did not justify media-callback complexity.

## Short comparison

Same M4 / 16 GiB / macOS 27.2, new processes, Release, Apple Development signing, 1080p SDR NV12, hardware-required H.264, cap 30 FPS. Each run lasted 35 seconds; sampling began after 5 seconds and covered about 15 seconds. No profiler was attached to CPU samples. Both reported Battery Power, 47%, discharging; brightness / background work were uncontrolled, with no random order or repetition.

| Measure | Before | After |
| --- | --- | --- |
| App CPU (100% = one core) | 14.25% | 10.99% |
| Peak RSS | 104.27 MiB | 101.28 MiB |
| Shared WindowServer CPU | 36.77% | 34.78% |
| Encoded in 35 s | 1011 | 1010 |
| Skipped / invalid | 0 / 0 | 0 / 0 |
| Peak / final in flight | 2 / 0 | 2 / 0 |
| Highest thermal state | nominal | nominal |

The 3.26 percentage-point (~23% relative) CPU reduction is preliminary and includes fixture rendering. It has not been demonstrated for real desktop streaming. The revised fixture makes direct production comparisons with older fixture runs inappropriate. RSS does not prove permanent savings; shared WindowServer changes cannot be attributed solely to this patch. GPU / media power and battery were not measured.

Release build and `codesign --verify --strict` passed. Both real runs completed with passed=true, no system interruption and restored displays. Title placement was not visually compared; the normal control window was unchanged. No implementation-mirroring UI test was added.

[Apple Canvas](https://developer.apple.com/documentation/swiftui/canvas) DocC / Markdown was read on November 6: Canvas provides immediate-mode drawing, not a promised percentage saving. Separating Text follows local profile evidence. Canvas is macOS 12+; deployment remains macOS 14 with Xcode 27.2 / Swift 6.4.2. Stable / beta channel status was not separately verified.

An initial sandbox xctrace query failed on cache access; the authorized template query worked. The actual profile used sample, not Instruments Time Profiler / Allocations. Raw files stayed local and untracked. Allocation sources, fixed cadence, real text quality, sustained memory and energy budgets remained open. Earlier static-content savings did not complete production acceptance.
