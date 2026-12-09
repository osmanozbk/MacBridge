# Performance

Low additional Mac battery, CPU and memory cost takes priority over forcing a constant frame rate. A second desktop still costs WindowServer rendering, capture, encoding and network energy. App CPU alone does not measure that total.

## Current bounds

| Setting | Value |
| --- | --- |
| Display | 1920 × 1080, SDR, 1× |
| Codec | Hardware-required H.264 Main, NV12 / Rec. 709 |
| Cadence | Cap 60; actual rate varies with content and hardware |
| Bitrate target | 12 Mbit/s |
| Capture queue | 3 |
| Encoder inputs | At most 2 |
| Transport | 1 unacknowledged frame, 1 latest pending raw surface |
| Access unit | At most 2 MiB |
| Receiver queue | 2 frames, 250 ms age limit |
| ACK stall deadline | 2 s first frame, 1 s thereafter |

No capture, encoder, frame timer or continuous discovery runs on an idle Mac. Frames stay outside UI state, media work stays off the main actor, and static content avoids redundant encoding while retaining its final update. OS/framework buffers are additional to these app bounds. [Protocol](video-stream.md).

## Measurement method

Use a Release build without profiling/debugger overhead unless that overhead is the subject of the run. Record commit, OS, hardware, GPU/driver, network, power source, brightness, Low Power Mode and desktop workload. Keep those conditions fixed between comparisons.

Compare normal use with the app off, display-only operation, and capture/encode/transport using the same content. Warm up before sampling. Repeat sustained moving-content samples rather than inferring savings from lower activity or a failed stream. Long battery comparisons need matched unplugged sessions; short battery-percent changes and Activity Monitor Energy Impact are not watts.

Measure app and WindowServer CPU, footprint/RSS trend, encoder timing, skipped frames, queue age, traffic and thermal state. Use Time Profiler, Allocations and supported power tools as needed. Unsynchronized Mac/Windows timestamps are not end-to-end latency; measure optical latency independently.

`scripts/measure-process.py` samples CPU time and RSS using macOS ps. `scripts/measure-paired-stream.py` coordinates an explicit run; `scripts/summarize-power.py` summarizes local powermetrics output. These are developer tools, not runtime dependencies. Keep raw results under ignored `build/`; summarize relevant evidence in the PR or release notes.
