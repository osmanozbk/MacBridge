# Mac resources — short moving / static checks

November 7, 2026. User priority: 50–60 FPS is enough for now; minimize Mac CPU / RAM / energy rather than force fixed 60. This is not sustained energy / product acceptance.

## Fixture and method

--static-pattern pauses TimelineView and fixes the diagnostic bar, reporting staticPattern in JSON; moving remains default. Production already excludes non-complete notifications, so this is a workload comparison, not a new production optimization gain. Hardware-required encoder, SDR NV12 / 1080p, SCK queue 3, encoder 2 and single network credit remain. Normal Mac detailed timing stays off.

M4 Air / 16 GiB / macOS 27.2, Xcode 27.2 (27B52), Swift 6.4.2, target 14. Signed Release, cap-60 25-second runs, AC / Low Power Mode off. Moving then static, fresh processes. After ~5 seconds, ps sampled ~15.3 seconds at 1 Hz. Existing control app remained open, separately from the measured diagnostic process; no debugger / profiler attached. Brightness / background uncontrolled, one repeat / short warm-up. CPU 100% = one core; RSS is not footprint / GPU / IOSurface total. Shared WindowServer is not app-attributable. No helper / GPU / watt / battery / leak guarantee.

| Local, no network | Moving | Static |
| --- | ---: | ---: |
| App CPU (%) | 17.44 | 2.42 |
| Sampled RSS peak (MiB) | 105.19 | 110.25 |
| Shared WindowServer CPU (%) | 36.65 | 17.27 |
| Encoded in 25 s | 1410.00 | 79.00 |
| Encoded bytes | 787521.00 | 194763.00 |

Both completed, no encoder skips / errors, final in flight zero, thermal nominal, display restored. Static reduced encoding / CPU, but RSS was not lower; no RAM savings claim. Startup / appearance changes count as frames.

## Real Windows stream

Moving 25-second cap-60 mTLS to saved laptop: CPU 19.93%, sampled RSS peak 112.95 MiB, shared WindowServer 28.52%; encoded / ACK 1043 / 1043 in 25.183 active seconds, 41.42 ACK / s, 1047 complete source frames. Prior ~54 FPS was not universal. No extra queues; display restored; Windows displayed count not separately read.

First static attempt expired with the Windows listener (user confirmed) and was excluded. After restart, static 25-second run: 68 / 68 encoded / ACK, CPU 1.84%, RSS peak 112.61 MiB, WindowServer 22.10%, final in flight / invalid zero, display restored. Last complete capture was ~2.37 seconds after first; no new encoding / sending once unchanged, no artificial 60 / retransmit. activeSeconds ends at last ACK for static content, not full-session FPS. User confirmed image remained throughout and Windows 68 / 68. This accepted short static-image retention without redundant frames on real Windows.

## Separate Allocations profile

Initial normal Release attach failed access. A same-identity MacBridge-Profile.app with get-task-allow only on that copy allowed 10-second Allocations attach (10.776 s) in a 30-second local motion run. Result: 1528 encoded, zero skipped / final in flight, nominal / restored. Profiled CPU / FPS excluded from normal tables.

Heap + anonymous VM cumulative allocations 51.35 MiB, heap 37.51 MiB, not instantaneous RAM / footprint. Freeing pre-attach objects can make net persistent negative, not leak proof. Call Trees: main root 26.27 MB / 68.8%, CoreAnimation transaction flush 21.38 MB; fixture rendering prominent. CaptureOutput chain 1.05 MB / 2.7% / 9264 allocations, encoder subtree ~610 KB, including VT / CoreVideo internals. Percentages belong to that call-tree view, not total VM. No evidence justified unsafe CF metadata access at this stage; media path unchanged.

### Real-app content without Canvas

--validate-capture --desktop-content captures only our virtual display, no test window / physical screen / recording / network. It rejects --static-pattern; default fixture remains, JSON desktopContent identifies mode. No production UI / encoder / queue change.

Signed normal Release 120- and 90-second runs passed using a nonpersonal 200-line TextEdit document moved to MacBridge (menu target changed to Built-in Retina Display). First sample overlapped shutdown with only one second and was excluded. In the second run, separate 15-second untouched / short up-down scrolling windows were sampled without compiler / profiler; CUA was active.

| Second run | Untouched document | Short scrolling |
| --- | ---: | ---: |
| Sample (s) | 15.010 | 15.007 |
| App CPU (%) | 8.661 | 8.529 |
| RSS initial / peak / final (MiB) | 108.83 / 108.84 / 102.22 | 97.91 / 97.92 / 97.67 |

One intervening footprint sample: 41,944,048 bytes ≈40.00 MiB; rounded lifetime peak 41 MB. Not RSS / system / GPU / helper total or comparable RAM saving against earlier tables. Ninety-second total: 4104 complete / 4103 encoded, 1 skipped, peak 2 / final 0, invalid 0, nominal / restored. Untouched document still produced frames; entire desktop stability was not proven, so not static acceptance. Bursty interaction is not sustained scrolling / 50–60. Different work prevents comparing ~8.5% to old 17–20% as savings. TextEdit document closed; Windows / WindowServer / GPU / energy not measured.

```sh
sh scripts/build-macos.sh
python3 scripts/prepare-macos-profile.py
# Attach to the separate timed profile copy's PID:
xcrun xctrace record --template Allocations --attach PID --time-limit 10s --output build/allocations.trace
# Historical normal Release path; use the current build path when reproducing:
open -n -W build/MacBridge.app --stdout /tmp/macbridge-desktop.jsonl --args --validate-capture --fps=60 --duration=120 --desktop-content
```

Profile helper uses the normal Apple Development signer, verifies unchanged original / nested copy signatures, refuses ad-hoc and never adds debug permission to the normal build. Generated profile copy was removed afterward. Raw traces / XML / JSON / test document remained ignored; xctrace TOC can expose process environment and should not be shared verbatim.

Read November 7 UTC: [memory use](https://developer.apple.com/documentation/xcode/gathering-information-about-memory-use), [notarization issues](https://developer.apple.com/documentation/security/resolving-common-notarization-issues), [paused animation](https://developer.apple.com/documentation/swiftui/timelineschedule/animation(minimuminterval:paused:)) (macOS 12+), [queueDepth](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/queuedepth). Decisions: separate debug profile, no normal get-task-allow / library-validation / SIP change, paused schedule avoids updates, queue 3 retained. No promised savings or SDK / target / release-channel change.

## Follow-up checks and decisions

Retain event-driven static work reduction; do not add repeats / queues to force cadence. Compare real source drawing outside sender, repeated footprint / surfaces / trends and controlled total-system energy before optimizing a proven hot path. [Easy pairing/reconnect](easy-pairing.md) was user-accepted; restart / forget remained separate.

Static command: --validate-capture --fps=60 --duration=25 --static-pattern; remove final flag for motion. Saved-peer transport: --stream-paired --host=WINDOWS_IP --fps=60 --seconds=25 --static-pattern. Raw numeric reports only, no pixels.

Release / signature and two CLI-bound tests passed; eight local real-encoder / mTLS scenarios covered 30 / 60 / static / delayed-wrong ACK / stall / disconnect / wrong ready, all restoring display. Static loopback eight seconds 70 / 70 is not Windows decoder acceptance. Existing Windows 0.1.6 was used for physical runs; its code / protocol unchanged. Desktop-mode two parameter checks, profile signatures and 120 / 90-second runs passed; no unnecessary Windows decoder rerun for a local-only mode.

November 10 final check read the previously unfinished five-second default fixture: 223 encoded / 1 skipped, invalid / final in flight zero / restored. Parameter tests and profile tool passed, normal get-task-allow=false / copy=true, nested signatures verified; copy removed. No new performance / energy measurement; preceding numbers remain November 7.

## November 10: target-rate resource sample

The earlier 190 / 30 / 6.3 FPS / 4.15% CPU did not represent target work. After timing showed 1683 / 1683 at 55.93 FPS, resources were resampled with the same text. Source 13ac46d plus CLI start / PID markers only; encoder / bitrate / queue / Windows runtime unchanged.

[External helper](../scripts/measure-paired-stream.py) reuses measure-process.py. CLI desktop-ready emits its PID; one video-active marker identifies capture. Preparation 60 seconds, baseline at seconds 35–55, active 20-second window starts three seconds after video-active. Footprint outside CPU windows. Marker polling at 100 ms belongs only to developer tooling, not normal GUI. Process start identity and boundaries reject baseline / startup or active / shutdown overlap. Successful stream / display cleanup / zero invalid / final in flight / equal encoded-ACK required. validResourceWindow and target 50To60Met are separate; both true here. Marker count / order / PID checked.

M4 / 16 GiB / macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2 / target 14. Signed separate CLI process with detailed timings (off in GUI), not total of other app instances. AC / 80% / not charging at both ends, Low Power Mode off, brightness / background uncontrolled, no debugger / Instruments / compiler. Same separate Safari 120-line fixture, 20-second stop / scroll cycle, moved / filled 1920 × 1080 before baseline; no agent UI actions during samples. Safari / WebKit CPU not separately sampled; sequential same PID, not balanced fresh-process three-repeat acceptance.

| Measure | Display only | Windows stream |
| --- | ---: | ---: |
| Resource window | 20.008 s | 20.009 s |
| App CPU (% one core) | 0.000 | 14.543 |
| RSS initial / sampled peak / final MiB | 84.92 / 84.92 / 84.88 | 102.19 / 105.55 / 102.81 |
| Footprint initial / final MiB | 28.66 / 28.61 | 39.39 / 37.34 |
| Shared WindowServer CPU (%) | 44.281 | 45.071 |

Active one-second CPU ~12–17% one-core, not full-chip percent / watts. Baseline zero is ps resolution. Two footprint endpoints are not peak / RSS / system / GPU memory. CLI timing cost is included, not guaranteed identical to GUI. Shared WindowServer 44.28→45.07 cannot be causally attributed from one run. Earlier unequal-work 17–20% / 4.15% are not saving baselines.

Frame / FPS results cover the whole 30-second transport containing that 20-second window: 1693 / 1693, active 30.118 s, 56.212 ACK / s. No separate 20-second frame count. Source 1706 / 30.101 s; H.264 bytes 12,731,334. Encoder mean~8.64 ms, ACK~8.04 ms, not optical latency. Peak 1 / final 0 / invalid 0, passed / restoredDisplay true, stderr empty. Credit rejects 980, pending resubmissions 967, replacements 13 are not transmitted H.264 loss. Windows displayed count was not independently read; earlier 1683 result must not be reused for this run.

Display removed, only test Safari window closed / user tabs preserved. This measures short target-rate Mac cost, not watts / battery / long trend / helpers / system total. Controlled energy remained next.

```sh
open -a Safari scripts/fixtures/text-scroll.html
python3 scripts/measure-paired-stream.py --host=WINDOWS_IP --prepare-seconds=60
```

Ready saved receiver required. Separate test tab, move / fill within first 35 seconds, keep content / layout unchanged. result.json in new ignored folder includes both resource windows/video; this run build/paired-resources-rxnpoxn5/. Release / signature / Python syntax and actual saved Windows run verified, including three event order / PID / durations / target / stderr / cleanup. Eight protocol scenarios were not repeated for external markers alone. [processIdentifier](https://developer.apple.com/documentation/foundation/processinfo/processidentifier) full DocC read November 10 UTC (macOS 10.0+): use own CLI PID / start identity rather than arbitrary pgrep selection. SDK / target / trust unchanged.
