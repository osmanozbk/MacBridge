# Video protocol

The Mac sends one 1920 × 1080 SDR H.264 stream over the existing pinned mutual TLS connection on TCP 54433. Initial pairing uses a separate authenticated UKEY2 channel. See [security](security.md) and [pairing components](../pairing/README.md).

## Framing

All integer fields are big-endian. Reserved bytes must be zero.

| Message | Fields |
| --- | --- |
| Startup, 16 bytes | `MBV1`, uint16 width, uint16 height, uint8 FPS (30 or 60), uint8 codec (1 = Annex B H.264), six reserved bytes |
| Ready, 4 bytes | `MBV1`, sent after receiver profile validation and decoder startup |
| Access-unit header, 32 bytes | `MBF1`, uint32 body length, uint64 sequence, uint64 microsecond timestamp, uint8 key flag (0 or 1), seven reserved bytes |
| ACK, 12 bytes | `MBA1`, uint64 acknowledged sequence |

Normal UI uses the cap-60 profile; 30 remains available for explicit diagnostics. Sequence starts at zero and has no holes. The first timestamp is zero; later timestamps increase and must fit conversion to signed 100 ns units (`Int64.max / 10` microseconds).

Each body is 5 bytes–2 MiB. Length is validated before body allocation. Annex B uses four-byte start codes, at most 1024 NAL units, and validated SPS/PPS/IDR structure. The sender converts VideoToolbox's four-byte AVCC lengths and prepends SPS/PPS to IDR frames. Partial messages, invalid flags, reserved fields, order or timestamps fail the session. EOF is normal only at a frame boundary.

ACK means decoder input was processed; it is not proof of physical screen presentation or optical latency. A decoder may still delay or skip decoded presentation. The Mac additionally requires successful TLS certificate verification before capture starts.

## Backpressure and lifetime

The sender permits one unacknowledged frame. A full credit retains only the latest raw surface, replacing an older pending image. Returning credit schedules at most one media continuation. Encoded dependency frames are not discarded to catch up.

ScreenCaptureKit queueDepth is three and the hardware encoder permits at most two inputs in flight. Windows has a two-slot decoder channel, a 250 ms queue-age limit and one owning MTA worker. COM, Media Foundation and GPU resources are released on that worker. These application limits do not describe all OS or driver memory.

The first ACK has two seconds for decoder warm-up; later ACKs have one second for short resize/driver stalls. One rescheduled timer bounds stalled frames; there is no per-frame task or polling. Increasing this failure deadline adds no credits or frame backlog. It also means an unavailable receiver can take longer to be declared stalled.

Normal sessions have no total-duration or connection-count quota. Rejected clients do not stop the listener. TLS startup has a five-second limit; the Mac waits at most ten seconds for readiness. Socket keepalive detects transport loss. There is no automatic reconnect, format switching or bitrate adaptation.

Stop gates new samples, cancels networking, drains/releases encoder resources and removes the virtual display. Explicit timed completion waits for the last ACK; user/system interruption closes immediately. A blocked platform-driver call is not guaranteed to return within an application timeout.
