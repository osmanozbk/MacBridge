# Lock and session lifecycle — November 6, 2026

Initial implementation, 17 automated tests and user-generated real-lock cleanup passed on this Mac. Physical sleep / wake, permission withdrawal and the general lock-security boundary remained incomplete. This is [step 1](next-steps.md); the earlier defect is in [stability validation](stability-validation.md).

## Behavior and limits

Observers register during applicationWillFinishLaunching because Apple can deliver an inactive-session launch notification before didFinishLaunching. Workspace system / display sleep-wake and session active-inactive notifications are observed. Distributed com.apple.screenIsLocked / com.apple.screenIsUnlocked names are isolated in one file, without another framework, service, package or idle polling.

Lock, system sleep, display sleep and inactive session are independent blockers. Clearing one cannot clear the others; programmatic starts also reject blockers. Stop synchronously closes frame admission and cancels pending startup, then shared asynchronous cleanup releases stream / encoder / display. Wake / unlock only clears its blocker; no automatic capture / display creation. A user restarts and permission is rechecked.

The existing active one-second monitor also checks recording permission. Loss closes admission and triggers full cleanup; there is no idle permission timer. macOS may terminate the process when permission changes; physical TCC behavior still requires validation.

Official sources read November 6, 2026, Xcode 27.2 (27B52), Swift 6.4.2, macOS 27.2, target 14 unchanged; release channel not independently verified:

| Source | Decision and limitation |
| --- | --- |
| [sessionDidResignActive](https://developer.apple.com/documentation/appkit/nsworkspace/sessiondidresignactivenotification) | Workspace center; early launch delivery possible. Not promised for every screen lock. |
| [DistributedNotificationCenter](https://developer.apple.com/documentation/foundation/distributednotificationcenter) | Main run loop observation. Delivery can be delayed / dropped; not authenticated communication. |
| [Apple DTS](https://developer.apple.com/forums/thread/850327) | Lock / unlock names are implementation details, not supported API contracts. |
| [Chromium implementation](https://chromium.googlesource.com/chromium/src/+/377fb3e653c9493d2/ui/base/idle/idle_mac.mm) | Independent use of the same names, without importing code or establishing a support guarantee. |
| [Capture preflight](https://developer.apple.com/documentation/coregraphics/cgpreflightscreencaptureaccess()) | Before start and during active monitoring; real withdrawal / OS termination not yet tested. |

Notification payloads are ignored. Spoofed lock can stop a session; spoofed unlock cannot start capture / change TCC. Notifications are nevertheless **not a security boundary**. Initial isScreenLocked=false is not proof of an unlocked session after a missed event or launch while locked. This limitation was not closed by local continuous-stream tests.

## Validation

Tests cover independent blockers, duplicate lock / unlock, notification mapping and no automatic restart. An opt-in real-display test injects the lock handler, verifies removal and no recreation on unlock; it does not lock the computer. Existing 20 display cycles, concurrent stop, hardware encoder and counters remain.

Physical procedure: start a permitted signed local experiment; user presses Control–Command–Q, then unlocks through macOS; inspect display removal, no automatic restart and explicit permitted restart. Sleep / wake and permission withdrawal are separate. Never modify TCC / security settings programmatically or collect passwords.

## First real lock

With the user's approval, signed Release ran --validate-capture --fps=30 --duration=120 --expect-system-pause. After confirmed capture, the user locked and was asked to unlock after about five seconds. No synthetic notification was sent.

Result: passed=true, stage=complete, systemPauseObserved=true, simulatedSleepNotification=false, elapsed 13 s; 400 encoded, 1 skipped, 0 invalid, peak 2 / final 0 in flight, thermal nominal. Original display set restored; independent public CoreGraphics query showed only the original physical ID / dimensions / position / mirroring. The fixture intersected a visible display.

120 s is a deadline here; early system-event cleanup is success. Combining --expect-system-pause with synthetic interruption / mode changes is rejected, and no event fails. Parser checks passed. The report aggregates stopping events and does not identify first notification or lock-to-stop milliseconds. The process exits after reporting, so this did not verify same-process unlock. Blocker clearing / no automatic start had separate unit tests.

Normal app relaunch showed permission ready / display off. Explicit UI start completed a static 30-second check: 893 notifications, 14 encoded, 0 skipped, no error; display removed afterward. Not an FPS benchmark or same-process unlock acceptance.

## November 11: same-process unlock with Windows

Runtime fdc8fdf, documentation HEAD 0af9523, M4 Air → Ethernet MacBridge-DESKTOP-V6L85SV, 1080p / cap 60. Normal GUI PID 88214 (local start 11: 39: 56) stayed the same before / after lock. The user confirmed physical lock / unlock; no synthetic event / password collection. Mostly static desktop, not clarity / cadence testing.

- Display IDs were [1] initially, [1, 84] during transport. A temporary 1 Hz observer saw [1] again at 09: 00: 10.921 UTC until explicit Connect. Only IDs were recorded, no pixels. Lock / unlock were not independently timestamped, so exact detection / physical-screen timing is unknown.
- Unlock showed system-event stop: session counter 42 s, 183 encoded / 183 Windows ACKs, display / capture off, create available. The 42 s is not detection latency; first notification was not isolated.
- No automatic restart without relaunch / user action. Same-process idle 10.009 s: CPU counter unchanged, 0.0% at one-core resolution, RSS 112.08 MiB. No battery / footprint / helper measurement.
- Explicit Add display → saved desktop → Connect reused trust without code / fingerprint in the same PID. New display ID 85; explicit GUI stop after 65 s: 80 encoded / 80 ACKs, display off. Counts come from Mac ACKs, without separate Windows text or continuous human observation.
- The temporary observer ended after 180 intervals; its final log may contain [1, 85] because reconnection happened within it. Later GUI stop independently verified removal.

Ignored evidence: build/paired-lock-baseline-displays.jsonl, paired-lock-displays.jsonl, paired-lock-after-unlock-process.json. Observer was a temporary / tmp tool, not an app idle timer.

## Stale status message fixed

The reconnected stream still displayed the previous system-event error because startStreaming did not clear errorMessage. An accepted new user attempt now clears it; new failure still appears. Wording now says select Add display rather than implying app relaunch. Task.checkCancellation runs before permission / identity / network work for canceled startup. Media / ACK / queues unchanged.

Regression verifies lock / unlock → new attempt clears stale error, immediate cancellation starts no capture / display / transport and creates no fake failure. Physical lock occurred before this small fix; afterward unit tests/current-build connection checks were used, not a claimed repeated physical lock.

Read November 11 UTC: [CGGetOnlineDisplayList](https://developer.apple.com/documentation/coregraphics/cggetonlinedisplaylist(_:_:_:)) includes active / mirrored / sleeping online displays (macOS 10.2+), so a list alone cannot prove drawable / pixel safety; installed C signature checked. [Task.checkCancellation](https://developer.apple.com/documentation/swift/task/checkcancellation()) throws on cancellation (macOS 10.15+), compatible with target 14. SDK / notification contract unchanged; private names remain outside a verified security boundary.

Signed Release / default tests including startup / cancel regression and eight local real-media scenarios passed (build/video-check-umqon99g). Opt-in hardware / display checks are separate; media scenarios used real encoder. Updated GUI reconnected to Windows without stale error, explicitly stopped after 17 s / 49 encoded and returned ready; ACK counter not separately read. Final public set [1] (build/paired-lock-updated-final-displays.jsonl). No Windows source change / CI rerun needed. Physical sleep / wake / permission withdrawal remains open.
