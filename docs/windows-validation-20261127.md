# Real Ethernet receiver — November 27, 2026

## Setup and preflight

M4 Air / 16 GiB, macOS 27.2.1, Xcode 27.2 / Swift 6.4.2, Mac 0.1.8. HEAD `cf248e4` changed docs only; runtime was `c25cc22`. The user pulled / ran the saved Windows desktop and confirmed Ethernet. Windows HEAD / GPU / driver / RAM were not collected. Discovery found saved MacBridge-DESKTOP-V6L85SV at 192.168.1.3: 54433 with video mode / matching pin, without manual IP / fingerprint or trust changes. Initial normal mostly blank desktop connected without code and stopped explicitly at ~22 s with display cleanup; not an FPS sample.

Mac AC / 80% / not charging; brightness / background / temperature uncontrolled. This is functional / resource evidence, not battery or comparative optimization acceptance.

Signed `--stream-paired --host=192.168.1.3 --fps=60 --seconds=30`, own synthetic bar, 1080p SDR NV12, hardware-required H.264, target 12 Mbit / s; credit / queues / deadlines unchanged:

| Measure | Result |
| --- | ---: |
| Mac encoded / ACK | 1599 / 1599 |
| User's Windows received / displayed | 1599 / 1599 |
| ACK cadence | 53.03 FPS |
| ACK mean / max | 5.16 / 130.32 ms |
| Encoder mean / max | 7.63 / 73.81 ms |
| Windows decoder mean / max | 0.64 / 34.16 ms |
| Windows queue | 0.04 ms |
| Windows TLS ACK write | 0.05 ms |
| Encoder peak / final in flight | 1 / 0 |

passed / restoredDisplay true, invalid zero. User saw the bar. Capture callbacks 1733, complete 1732, credit rejects 211, latest raw resubmissions 78: different counters, not summable loss. The bounded latest raw slot prevented growing stale backlog. ACK includes network / TLS / scheduling / decoder-presentation submission, not optical latency; displayed count is not scan-out latency. Raw `/tmp/macbridge-win-preflight-20261127.jsonl` / `.stderr` was copied to the long-run folder; no pixels saved.

## Long attempt failed at 302 seconds

`--stream-paired --host=192.168.1.3 --fps=60 --continuous-test --seconds=1800` did **not** complete 30 minutes. At ~302 s the Mac stopped on ACK timeout: passed=false, manualStopRequested=false, restoredDisplay=true, final inFlight=0 / peak 1, invalid 0.

Mac encoded 14767 / ACK 14766, ~48.93 FPS until last successful ACK. ACK mean 7.11 / max 205.17 ms; max includes successful ACKs only, not the final unanswered frame / deadline. Encoder max 26.36 ms.

User screenshot: received 14767 / displayed 14764; decoder mean 0.77 / max 106.85 ms, queue 0.06, TLS mean 0.05 ms. Windows received the final frame, while Mac did not record its ACK. Presentation / input / ACK are distinct stages; the three-frame presentation difference does not explain the timeout. Old diagnostics lacked final-frame / max-write details, so decoder / network / TLS / Mac scheduling cannot be isolated.

The user had another window open and did not remember whether the display dimmed / locked. The ~302-second timing does not establish power policy as cause. The next run should keep the receiver foreground / screen on.

After first 120 s, a 182.0 s window: CPU 18.98% one-core, RSS 115.69→115.86 / peak 115.89 MiB. Footprint at 120 s: 122.84 MiB; later samples not reached. Shared WindowServer CPU 44.06%, without baseline attribution. External 1 Hz sampling included Canvas / diagnostics; no Mac UI actions. Test-only caffeinate-i ended afterward. Failed run is not long-memory / energy acceptance; raw first / last-five-minute fields both cover the same 182 s, not independent trends. Ignored `build/windows-long-20261127-6a41lnl5`.

## Added failure diagnostics

No root-cause fix was claimed. Mac collectTimings saves one first-failure snapshot: pending sequence / bytes / wait, callback lateness and that frame's local send completion. It survives close; old callbacks cannot update a newer frame. Windows keeps bounded total / max / last stage timing and separates last received from last successfully ACK-written sequence (zero is valid). Partial errors retain stage / timing in exception data / listener progress.

Receive→ACK uses one Windows Stopwatch clock; Mac send completion means local stack processing, not peer receipt. Zero for an unfinished stage is not measured zero latency. Protocol / mTLS / pins, first 2 s / later 250 ms deadlines, queues / FPS / bitrate stayed unchanged. No per-frame logs / Tasks, history / polling / runtime added. Windows formats summaries only at completion / error; normal Mac timing remains off.

Mac 37 registered tests passed with opt-in hardware / display / interop skipped. New snapshot tests cover sequence zero, incomplete send and unsigned-underflow boundaries. Eight signed local video / failure scenarios passed (`build/video-check-kqs70njf`), including snapshot survival after timeout / close. C# checks cover partial decode / write, independent averages / maxima and queue-error stage. Real localhost mTLS checks preserved inner cause plus timing, cancellation and port cleanup. WPF cross-build zero warnings / errors is not real Windows runtime acceptance.

Official sources read November 27 UTC: [NWConnection.SendCompletion](https://developer.apple.com/documentation/network/nwconnection/sendcompletion) describes stack processing (macOS 10.14+, target 14 unchanged); an initial symbol URL 404 was resolved through parent DocC. [Stopwatch.GetTimestamp](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.gettimestamp?view=net-10.0) and [Frequency](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.stopwatch.frequency?view=net-10.0) define local ticks / conversion. [Windows power contract](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate) was researched without changing power behavior or validating that hypothesis.

## Remaining scope

Connection cycles were not completed. At this historical point the listener allowed 16 total attempts per activation, requiring user restart between groups for 20 cycles. Later daily-mode quota changes are documented separately; this record is not current configuration guidance. New-process cycles do not establish same-process leak behavior.

Optical latency, text / color / GPU, Windows memory trend, controlled energy / battery, sleep / permissions, forgetting and clean-device installation remain separate. [Current plan](work-plan.md).
