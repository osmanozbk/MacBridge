# Preliminary performance sample — November 6, 2026

The user chose short sampling instead of an hour-long run because of time / usage limits. This begins [step 2](next-steps.md), without completing sustained / repeated or battery acceptance. Signed Release `89df12c` was measured without source changes.

M4 Air, 16 GiB, macOS 27.2; native controls and developer animation, 1920 × 1080, 1×, SDR / NV12, hardware-required H.264, cap 30, queueDepth 3, at most two encoder frames. Nothing was recorded / sent.

After 5 seconds, one ps call per second sampled app and WindowServer CPU time / RSS. Windows were about 15 seconds; idle collected 30 seconds and used its first ~15. This is not the planned two-minute warm-up. One repeat cannot establish p95, long memory trend or battery cost. CPU 100% means one core; zero at ps resolution is not zero energy. RSS is not footprint / unified memory. Shared WindowServer includes other apps and this chat; GPU / media / helper power was not measured.

Idle / display / static used one previously exercised process; animation used a fresh diagnostic process. Memory differences cannot isolate capture cost. Static content was the virtual desktop; animation rendering was inside MacBridge's CPU measurement. The physical-screen control window also contributes to WindowServer.

| Scenario | Window | App CPU | RSS initial / peak / final (MiB) | Shared WindowServer CPU |
| --- | --- | --- | --- | --- |
| Idle, display off | 15.20 s | 0.00% | 116.78 / 116.78 / 116.73 | 41.05% |
| Display only | 15.01 s | 0.00% | 117.02 / 117.05 / 117.05 | 44.90% |
| Static desktop, cap 30 | 15.01 s | 1.60% | 119.48 / 119.48 / 119.47 | 39.17% |
| Moving fixture, cap 30 | 15.01 s | 14.52% | 103.89 / 103.98 / 103.98 | 36.97% |

The static / moving difference is encouraging but source drawing and short windows prevent a final pipeline budget. Shared WindowServer ranking is confounded by uncontrolled background work. No app-off baseline was collected, so total system overhead is unknown.

Preparation reported AC Power / 48% discharging; sampling endpoints reported Battery Power / 48% discharging. Power conditions changed, brightness / work were uncontrolled, and no watts / hours were inferred. The installed powermetrics(1) manual describes estimated SoC power unsuitable for cross-device comparisons. `sudo -n powermetrics --samplers cpu_power,gpu_power -i 1000 -n 1` required authentication and produced no sample. No password was requested / collected.

Remaining: fresh processes, two-minute warm-up, ≥10-minute windows and three repeats; app-off / display baselines; uninterrupted motion with interruption invalidation; matched energy / battery conditions; Instruments footprint / allocation analysis. Raw records stayed local; no timer, dependency or production optimization was added.

The animation completed 45 seconds: 1294 encoded, zero skipped / invalid, 28 non-complete notifications, peak two / final zero in flight, no system interruption, nominal thermal state and restored displays. Average ~28.76 encoded / s; the table covers ~15 seconds inside that run, not sustained acceptance.
