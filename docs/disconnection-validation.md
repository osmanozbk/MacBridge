# Receiver shutdown and physical disconnection — November 11, 2026

MacBook Air M4 → Ethernet receiver `MacBridge-DESKTOP-V6L85SV`, saved identities and mTLS, 1920 × 1080 / cap 60 FPS. Runtime `fdc8fdf` fixed the 120-second limit; documentation HEAD `0e608fe`. Normal Mac controls used the same process (PID 88214). Content was mostly a blank / static virtual desktop, not an FPS benchmark or matched animation resource comparison. Source, ACK and queue behavior did not change. Unit tests, fake receivers and physical disconnection remain separate evidence.

## User stops receiver

1. Mac **Add display → saved desktop → Connect** established streaming.
2. The user pressed Windows **Stop** after Esc; nobody stopped the Mac.
3. The Mac reported that Windows closed video or returned an invalid acknowledgment: 50 s session counter, 36 encoded / 36 ACKs. Virtual display off; create enabled, remove / local capture disabled. This generic error covers several cases, but the observed trigger was receiver shutdown.
4. Same-process idle sample: 10.010 s, CPU counter unchanged (0.0% at timer resolution; 100% = one core), RSS 109.80→109.83 MiB. Local untracked file: `build/receiver-stop-idle-process.json`.
5. The display stayed off after waiting and after the user restarted the receiver. Capture did not automatically resume.
6. A new explicit Mac Connect reused saved trust without a code / fingerprint.

The 50 s is session duration, not disconnection-detection latency; event / observation clocks were not measured. Cleanup is supported by UI state and idle sampling, not individual native-allocation profiling. Energy, battery, footprint and all helpers were not measured.

## Ethernet unplug / replug

1. After explicit reconnection, the user unplugged / replugged Windows Ethernet and later noted the pause may have exceeded 30 s. Events were not timestamped; neither exactly 30 s nor a millisecond detection time is claimed.
2. The Mac stopped on frame-ACK timeout: 31 s session counter, 86 encoded / 85 ACKs, display off, remove / local capture disabled. The 31 s is not detection latency. This exercised the frame deadline, not isolated keepalive / TCP probe timing on a completely silent stream.
3. Same-process idle sample: 10.015 s, CPU 0.1%, RSS 111.19→110.98 MiB. Local untracked file: `build/ethernet-disconnect-idle-process.json`. This is neither system energy nor a leak test.
4. The Mac remained stopped after replugging, without automatic capture.
5. Add display rediscovered the desktop; explicit Connect reused trust without another code / fingerprint or receiver restart.
6. Frames advanced. Explicit Mac Stop after 16 s ended at 46 encoded / 46 ACKs, no error, display off and ready to connect. The app was left idle.

Reconnection counts come from Mac ACKs; no independent copy of Windows' final text or uninterrupted visual observation was collected. Separate real Windows 8490 / 8490 and static 69 / 69 results are in [continuous sessions](continuous-session.md).

Repeated disconnect cycles, loss / delay injection, other network hardware and same-process recovery after real lock / sleep remain separate acceptance work. These checks do not explain the earlier isolated 54-second ACK failure.
