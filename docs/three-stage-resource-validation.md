# Three-stage comparison with the same content — November 10, 2026

Signed normal Release `2120b18`. Only measurement tooling, fixture and documentation changed, not sender / receiver runtime. These preliminary samples separate display-only, local capture / encoding and real Windows transport; they are not controlled energy or sustained acceptance.

M4 Air, 16 GiB, macOS 27.2 (26B123), Xcode 27.2 / Swift 6.4.2, target macOS 14. Start / end: AC, battery 80%, not charging, Low Power Mode off. Brightness / background work were uncontrolled. One process, order display → encode → stream, without three balanced fresh-process repeats; warm-up / allocator caches can affect memory.

The [local fixture](../scripts/fixtures/text-scroll.html) then contained 120 Turkish text lines in a separate Safari window. CSS cycles through 10 seconds stopped and 10 seconds forward / back scrolling over 20 seconds, without network / user data / JS timers. The window was moved to MacBridge, filled at 1920 × 1080 and checked visually / by menu. This repeatable synthetic workload is neither manual TextEdit nor continuous video; drawing runs in Safari / WebKit.

Each valid window covers ~20 seconds / one cycle at 1 Hz CPU-time / RSS sampling. CPU 100% = one core. Initial / final `footprint --pid … --noCategories` samples were outside CPU windows, not footprint peaks. No debugger, Instruments or compiler ran. CUA was open but performed no UI action during valid windows. Safari / WebKit / GPU / media helpers were not separately sampled; WindowServer is shared.

The first encoding window overlapped shutdown by eight seconds: its 5.45% result was rejected. The repeat sampler was prepared first; UI still showed local capture at second 26 and streaming at second 25 when sampling ended.

| Measure | Display only | Local capture + H.264 | Real Windows stream |
| --- | ---: | ---: | ---: |
| CPU window (s) | 20.010 | 20.008 | 20.009 |
| App CPU (% one core) | 0.000 | 8.996 | 4.148 |
| RSS initial / peak / final (MiB) | 90.02 / 90.02 / 90.02 | 116.33 / 116.36 / 116.09 | 119.91 / 120.75 / 120.42 |
| Footprint initial / final (MiB) | 32.49 / 32.49 | 48.28 / 48.22 | 50.25 / 48.61 |
| Shared WindowServer CPU (%) | 45.516 | 48.422 | 47.513 |

RSS is not footprint; adding GPU surface sizes does not establish system memory or battery cost. Zero sampled CPU is resolution-limited. Later phases can retain earlier caches, and short stable memory is not leak acceptance.

## Work performed

Local repeat, cap 60 / 30 seconds: 1726 notifications, 1628 encoded, zero skipped; ~54.3 encoded / s session average. Display stayed open afterward.

Two pre-stream attempts failed with `unsatisfied (Local network prohibited)` although Windows discovery / TCP were reachable. After the user granted Local Network access, mTLS worked without changing identity. Failed attempts are excluded. The generic 10-second readiness error did not explain permission denial clearly; clearer reporting was follow-up work.

Discovery found saved `MacBridge-OSMAN`, `192.168.1.4:54433`, video mode. Thirty seconds, cap 60: 1208 notifications, 190 encoded, 103 skipped, 190 ACKs; no Mac UI error and display removed. Latest raw-frame replacement means notifications minus encoded need not equal skips. Detailed production timing was off.

**Work was unequal:** 190 / 30 ≈ 6.3 ACK / s missed the 50–60 target. Thus 4.15% CPU is not a network optimization saving. Single-credit ACK pacing may limit production, but these data cannot separate network, decoder / presentation and ACK cost. ACK means decoder input accepted, not physical presentation / optical latency. The user's screenshot confirmed 190 received / 190 displayed, decoder 2.62 ms mean / 113.78 ms max, queue 0.14 ms, TLS ACK write 0.36 ms. These belong to this run; [later timing](video-timing.md) is separate.

Only the test Safari window closed; user tabs were preserved. Diagnostics closed and virtual display remained off.

## Interpretation and reproduction

Display-only did not generate continuous sender CPU work, but shared WindowServer still used ~46–48% of one core. Local capture was ~9% CPU / 48 MiB footprint in this short sample; differing fixture results of 17–20% are not a savings baseline. Investigate decoder / ACK / network timing at equal work before changing queues or security. Watts, battery, total unified memory, sustained thermal behavior and repeated [standard acceptance](performance.md) remain open.

Open `open -a Safari scripts/fixtures/text-scroll.html`, separate that tab, move to MacBridge and Fill. Compare display-only, local cap-60 capture and saved-receiver streaming, maintaining content / layout and permissions. Use `python3 scripts/measure-process.py --pid PID --seconds 20 --output build/PHASE.json`; collect `footprint --pid PID --noCategories -j build/PHASE-footprint.json` outside that window. Prepare sampling before a 30-second test and verify it ends before shutdown. A temporary external driver sampled both PIDs in one loop; no runtime service was added.

Raw numeric / footprint records stayed in ignored `build/three-stage-2026-11-10/`. The fixture's historical SHA-256 was `d5a5203b93702c6563c90ffb741aa297f93911a1ea1a86988ea152e902bad8c4`; all three windows used that same content, subject to the workload / cache limitations above.
