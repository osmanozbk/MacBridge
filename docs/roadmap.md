# Stage history and completion criteria

Since November 27, 2026 this is a historical roadmap, not the current backlog. See [work-plan.md](work-plan.md). Each stage aims to resolve a measurable uncertainty without schedule / performance promises. Later evidence can supersede the initial status below.

## 0. Foundation

Completed: simple Mac structure, SwiftUI menu app, architecture / performance / security / development guides; visual control / result / permission / normal quit / relaunch checks. The skeleton did not stream. Windows was intentionally deferred until after initial Mac experiments.

## 1. Virtual-display feasibility

Completed: record OS / private CGVirtualDisplay creation / removal; System Settings extended display at 1920 × 1080 (Default); safe stop on programmatic mode changes; capture the app fixture within its own NSScreen bounds without mirroring; repeated / idempotent / immediate-cancel tests; Cmd+Q / relaunch with permission ready and display off; own-window recovery and original display dimensions / positions after SIGKILL.

Initial result: 20 cycles and normal user flow, synthetic sleep notification, mode-change and abrupt-termination cleanup. At that stage manual layout / mirroring, other-app windows, broader crash / restart / power events and isolated WindowServer / system cost remained open. The transition criterion was reproducible creation / removal on this Mac; incompatible private APIs require documenting failure before expanding the implementation.

## 2. Local capture and hardware encoding

Completed: local Apple Development signature / permission identity surviving rebuild; capture limited to this session's virtual display with primary / empty rejection; real moving 30 / 60 profiles for 30 seconds; hardware-required VideoToolbox tests; two-frame concurrency / repeated shutdown / error bounds; real pipeline through tests and normal controls; 873 encoded at cap 30 and 1654 at cap 60; final zero in flight / display cleanup; mixed active / locked 30-minute CPU / RSS / queue record.

Initial open work: other-machine permission / signature identity, sustained / repeated cadence, static / moving memory / energy, uninterrupted 30-minute motion. The mixed run exposed incomplete stopping on real lock; it was not production acceptance. Networking should follow a stable, understood Mac pipeline without continuous local preview.

## 3. Windows and authenticated connection

User authorization began November 6. Initial implementation: .NET 10 / WPF receiver, full-screen controls / source guide and Mac win-x64 cross-build/publish. At that point real Windows launch / UI was still pending.

Criteria: real two-platform TLS with defined authorization; manual initial trust, saved reconnect and forgetting; Keychain / protected Windows keys; wrong / unpaired identities / timeouts rejected; bounded framing and parser tests. Pass authorization checks before sending real screen content; synthetic data is appropriate for isolated experiments. Later [TLS](tls-probe.md), [pairing](pairing.md) and [easy pairing](easy-pairing.md) records cover implementation and acceptance.

## 4. Windows presentation

Criteria: Media Foundation decoder / GPU presentation, explicit hardware-support failure, authorized 1080p / full-screen on a real monitor, configuration / keyframe synchronization, measured clarity / latency / congestion / memory, accessible exit. Network throughput alone is insufficient. See [video transport](video-stream.md) for later implementation / results.

## 5. Optimization and daily use

Original criteria included static-work reduction, measured profile / adaptation decisions, [performance scenarios](performance.md), 30-minute and 20-cycle leak / backlog checks, sleep / lock / permission / disconnect lifecycle and cancelable reconnect. Later product decisions removed the normal 30 / 60 selector and automatic reconnect: use cap 60 and explicit user reconnection. Discovery was later implemented; HEVC / high resolutions / audio remain separate scope requiring need / evidence.

## Subsequent lifecycle and usage evidence

The [six-step plan](next-steps.md) followed this roadmap. Seventeen automatic tests and a user-generated real lock passed capture / display cleanup on this Mac; physical sleep / wake, permission withdrawal and missed / start-locked notification boundaries remained open. [Lifecycle evidence](session-lifecycle.md).

An empty TextEdit window was moved to the virtual display and returned after normal removal. Public API position / resolution / mirroring and same-session restart checks were added. Manual active-capture System Settings changes and other window types remained open. [Usage evidence](usage-validation.md).
