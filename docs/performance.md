# Mac optimization and measurement plan

The main quality goal is low additional energy, CPU and bounded, stable memory on the M4 Air. There is no promise of wired-display battery usage or zero latency. Short CPU / RSS and real frame measurements exist, as does a mixed active / locked 30-minute local run. Repeated controlled motion / energy acceptance remains incomplete. See [capture](capture-validation.md) and [stability](stability-validation.md).

## Implementation rules

App CPU alone misses WindowServer, source-app drawing, GPU / media hardware and Wi-Fi. Compare both app-off normal use versus streaming, and display-only versus capture / encode / transport. Record differences in desktop workload rather than treating them as identical.

1. Require hardware VideoToolbox encoding. Fail explicitly rather than silently falling back to software.
2. Pass ScreenCaptureKit buffers directly where possible. Avoid per-frame PNG / JPEG, NSImage / CGImage and large Data conversions. Measure necessary conversions; do not claim absolute zero-copy.
3. Own CVPixelBuffer / IOSurface lifetimes explicitly. Do not reuse buffers before encoder completion or retain them afterward. Avoid allocations when resolution / pools are unchanged.
4. Prefer supported encoder formats such as NV12; do not stack color / scale conversions. Support and legibility tests determine the final choice.
5. Keep media processing off the UI thread. No per-frame UI observation, Task or log.
6. Avoid encoding / transmitting unchanged content, while preserving cursor, new-client / reconnection updates and required keyframes.
7. Without a client, normal use runs no capture / encoder / video transport. Explicit timed local diagnostics are the development exception. Avoid continuous discovery polling / frequent timers.
8. Do not keep a local preview running. Sample optional diagnostics infrequently.
9. On disconnect, cancel and clean up sockets, streams, encoders, buffers and virtual displays. Do not add unnecessary wake locks or indefinite sleep prevention.

Idle has no timer, capture, encoder, network service or automatic scan. Timed local media tests summarize UI once per second. Create / remove transitions alone use at most 60 status attempts, 50 ms asynchronous waits and optional CoreGraphics synchronization. System calls add time, so this is not a strict three-second wall-clock guarantee. Twenty display cycles verify display cleanup, not leak freedom or battery savings.

## Bounded queues

ScreenCaptureKit queueDepth starts at 3; evaluate surface use / drop rates without exceeding Apple's documented limit. Count capture pools, encoder-held buffers and application queues separately. [Apple queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth).

Streaming retains one latest raw surface before encoding. While network credit is full, new content replaces old pending content; credit release encodes the latest state. Local encoding has no network waiting slot. Encoder input is bounded at two frames. Do not randomly discard encoded H.264 dependency frames.

The current protocol allows one unacknowledged frame and access units ≤2 MiB. Windows' channel holds two frames with a 250 ms decoder-queue bound. First ACK deadline is two seconds; subsequent frames 250 ms. These are failure deadlines, not session-duration quotas. OS socket / framework buffers are outside these app bounds.

## Current profile

| Setting | Decision |
| --- | --- |
| Display | 1920 × 1080, 1× |
| Color / codec | SDR, video-range NV12 / Rec. 709, H.264 Main |
| Cadence | No normal UI selector; cap 60 FPS, actual cadence depends on content / network |
| Resource priority | 50–60 FPS is enough; do not increase resource cost to force fixed 60 |
| Static content | Avoid redundant encoding; preserve the latest pending raw state |
| Bitrate | Target 12 Mbit / s, without guaranteed content-independent bitrate / clarity |

30 FPS remains developer-only. No automatic profile switching or repeated resolution / encoder recreation. 4K, HDR, HEVC and Retina scales are outside scope. The [long Wi-Fi run](wifi-long-validation-20261203.md) averaged 47.5 FPS, so the target is not met under all conditions.

## Comparison method

- Release build; separate debugger / Instruments overhead from energy measurements.
- Record OS / build, hardware / RAM, Windows GPU / driver / decoder, monitor, resolution / scale / FPS / bitrate, network band / signal and commit.
- Keep brightness, Low Power Mode, applications, room temperature and power source fixed. Note indexing / updates / background work.
- Warm up two minutes, then sample ≥10 minutes per scenario. Initially repeat three times; report median / range. This is not a demand to rerun everything for each small change.
- Battery comparisons need longer matched windows, e.g. 30–60 minutes. Short battery percentage changes and Activity Monitor Energy Impact are not watts.
- Observe mean / high-percentile CPU, footprint / peak / trend, encoder time, skipped frames, queue age, traffic and thermal state.
- Use Time Profiler, Allocations and supported energy tools; if needed use powermetrics in a separate session and disclose its overhead.
- Unsynchronized Mac / Windows timestamps are not end-to-end latency. Use a high-frame-rate camera observing both displays or verified clock mapping.

| Scenario | Expected behavior |
| --- | --- |
| Open, disconnected | No capture / encoding / video traffic or app polling |
| Static terminal / document | Fewer encoded frames / bytes than motion; image retained |
| Typing / scrolling | Legible text, measured latency, no accumulating backlog |
| Video / animation | Recorded cadence / resource / thermal behavior and visible drops |
| Slow / disconnected network | Bounded memory; no seconds of stale queued video |
| 30 minutes | No sustained post-warm-up memory growth; bounds preserved |
| 20 connect / disconnect cycles | No leaked displays / resources or per-cycle memory growth |
| Sleep / wake / quit | Consistent capture / network state and cleanup |

Numeric CPU / MiB / battery product budgets require measurements, not guarantees. If cost rises, profile the hot path before adding architecture. A dated Markdown record is sufficient; no reporting service is needed.

```text
Date / commit / build:
Mac / OS / RAM / Windows GPU and driver:
Network / power / brightness / Low Power Mode:
Scenario / duration / repetitions:
Resolution / scale / FPS / codec / bitrate:
Hardware encoder/decoder verification:
CPU (app + WindowServer) / memory initial-peak-final:
Energy method and result / thermal state:
Latency method and p50-p95 / drops / maximum queue:
Difference from prior version / decision / limitations:
```

## External process sampling

Find the PID in Activity Monitor or `pgrep -x MacBridge`; 12345 is an example:

```sh
python3 scripts/measure-process.py --pid 12345 --seconds 30 --output build/metrics-idle.json
```

Choose 1–3600 seconds, default ~1 Hz. Ignored build files stay untracked. CPU derives from process-time differences (100% = one core); RSS is KiB, not footprint / unified memory / leak proof, and may miss short allocation peaks. This helper excludes GPU / media hardware, VideoToolbox helpers, WindowServer and power; sample those separately where needed. Unmatched short windows cannot establish stable cost or battery budgets.

Developer Canvas rendering at cap 30 / 60 is included in diagnostic CPU; normal use has no such fixture. The initial idle 18-second sample showed 0% at ps resolution and ~100.6 MiB RSS, without proving zero power or leak freedom.

## Measurement history

- November 6: mixed active / locked 30-minute local run, RSS peak 111.19 / final 104.31 MiB, encoder peak two / final zero. Only the first ten minutes were continuously moving; later lock interrupted production. Aggregate CPU is not a motion budget. Details and the initial real-lock defect are in [stability](stability-validation.md).
- November 6: the user deferred long comparisons; ~15-second idle / display / static / motion windows are [preliminary only](performance-short-validation.md).
- Fixed fixture text moved outside the per-frame Canvas renderer. [Before / after](optimization-validation.md) includes fixture cost and is not a production savings claim.
- 0.1.4: single credit, raw skips counted, SCK queue three, local encoder bound two; native GPU presentation keeps pixels out of UI state. Initial / subsequent deadlines were 2 s / 250 ms, not final Wi-Fi tuning. A local five-second synthetic run returned 142 ACKs, not battery / cadence / optical acceptance. The latest pending raw surface prevents losing final static updates; releasing credit schedules work only when needed. TCP_NODELAY avoids Nagle delays for small ACKs. [Transport](video-stream.md).
- 0.1.5 made cap 60 the default at user request; 30 remained for diagnostics, without increasing credit / byte / surface bounds. [Full-screen checks](fullscreen-60fps.md).
- 0.1.6 added stage counters; [timing](video-timing.md) records the short 508-ACK run and limitations.
- November 7: [static / moving / real Windows samples](mac-resource-validation.md), not production before / after or battery measurements. `--desktop-content` separates fixture rendering from capture, with a separate profile-copy method.
- November 10: [three-stage same-text comparison](three-stage-resource-validation.md): local ~9% CPU, but real transport only 190 ACKs / 30 s, so its low CPU was not a saving.
- November 10: [56.21 FPS resource sample](mac-resource-validation.md): ~14.54% of one core, sampled RSS peak 105.55 MiB. An external tool verified same-process baseline / active windows. This is not system power / battery acceptance.
- November 10: [estimated CPU / GPU / ANE power](energy-validation.md) at 52.93 FPS showed a negative mean delta. Variable baseline load / short content windows prevented isolating additional power or battery cost. Controlled sustained / repeated energy acceptance remains open.
