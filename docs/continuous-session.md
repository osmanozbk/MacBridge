# Continuous video sessions — November 11, 2026 onward

## Current behavior

Normal Mac UI streaming has no duration quota. The 30-second Mac capture and 35-second decoder test limits are separate. Windows daily video listening does not expire at 15 minutes or after a total attempt quota; it stops on Stop / window close / fatal failure. TLS diagnostics retain 15 minutes / 16 attempts. Local capture / network measurements remain bounded developer modes.

Mac Stop releases capture / encoder / network / display through existing cleanup. Lock / sleep / session / display-change stopping remains, without automatic reconnection / capture. Windows can wait for another explicit Mac connection after a session ends.

Bounds unchanged: SCK queue 3, encoder 2, one network frame credit / latest raw surface, Windows channel 2. No per-frame Task / larger queue / periodic work; existing 1 Hz active health check stops with the session. Static content does not force artificial frames. Video sockets use OS TCP keepalive: 10 s idle, 5 s interval, 3 failures; not an app heartbeat or guaranteed instantaneous / exact 25-second detection. Unsupported socket options fail explicitly. First ACK 2 s / later 250 ms, TLS 5 s, preface / packet / queue-age / pin checks remain. A different Windows identity requires normal two-sided pairing, not trust transfer based on address.

## Initial validation

Mac Release / default tests passed duration / mode constraints: local capture cannot be unbounded; standard stream measurement≤30 s; saved-peer continuous developer test≤1800 s and cannot combine a diagnostic pin. Five real-display create / stop / synthetic-lock checks passed, not physical sleep acceptance. .NET mTLS cancellation / task / port and OS-readback socket options passed. Eight signed local video scenarios passed 30 / 60 / static / delayed-wrong-missing ACK / disconnect / wrong ready, all cleaning displays (`build/video-check-w5yhlsl5`).

Windows CI [42986184771](https://github.com/osmanozbk/MacBridge/actions/runs/42986184771), `74fd861`, passed socket / cancel / native / WPF / pairing/full-screen/boundaries. Initial test certificates had Schannel ephemeral-key failures; only test identities were reloaded through PFX, not user identity logic.

`--stream-paired --host=LOCAL_IP --continuous-test --seconds=45` exercises the same unbounded capture path then explicitly stops after 45 s. Reports continuousTest / manualStopRequested / restoredDisplay. Standard resource tool keeps 30-second methodology. Short checks are not sustained energy acceptance; native driver calls are not guaranteed forcibly interruptible.

Sources: [enableKeepalive](https://developer.apple.com/documentation/network/nwprotocoltcp/options/enablekeepalive), [idle](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveidle), [interval](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepaliveinterval), [count](https://developer.apple.com/documentation/network/nwprotocoltcp/options/keepalivecount), [Windows TCP options](https://learn.microsoft.com/en-us/windows/win32/winsock/ipproto-tcp-socket-options), [.NET SocketOptionName](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.socketoptionname?view=net-10.0).

## Ethernet desktop evidence

November 11: user approved MacBridge-DESKTOP-V6L85SV at 192.168.1.3 by matching code, explicitly replacing laptop trust.

- First normal session active at 49 s, ACK timeout at 54 s: 809 encoded, error / display removed. Not sustained acceptance. A mixed active / stopped 30-second CPU sample was rejected.
- Explicit 45-second continuous test: 1920 encoded / 1919 ACK; user Windows 1919 / 1919. Last encoded frame was not ACKed before stop, not equal encoded / ACK. continuousTest / manualStopRequested / restoredDisplay true, final inFlight 0 / peak 1, span 45.046 s, 42.60 FPS below target. Bounds unchanged. Mac ACK mean 3.06 / max 37.98 ms; Windows decoder 0.40 / 33.97, queue 0.04, TLS 0.03 ms. Not optical latency / root cause.
- Inside that run, 20.013-second process sample: CPU 18.188% one-core, RSS 103.38→103.38 / peak 103.64 MiB. No baseline / footprint / GPU / helpers / WindowServer / power; not comparable to different laptop / content.
- Normal code-free reconnect active at 37 s, button stop at 41 s, 47 encoded mostly static, no error. Next 10.010-second idle sample CPU counter unchanged 0.0% at resolution, RSS 113.12→112.94 MiB. Not battery / long-memory acceptance.

Raw ignored files: build/continuous-desktop-after-stop-process.json, continuous-desktop-pattern-process.json, continuous-desktop-static-process.json(the rejected mixed window), continuous-desktop-45.jsonl. The 54-second root cause remained open.

## Hidden 120-second timestamp limit and fix

An intended 180-second attempt failed at~120.66 s with invalid frame time: 4386 encoded / 4385 ACK, manualStopRequested=false, restoredDisplay=true, final inFlight 0. ACK max 31.40 ms until failure, so the earlier 54-second timeout did not recur. Sampler ended process_unavailable at 103.115 s, RSS peak 106.81 MiB, not completed two-minute acceptance.

The continuous change had missed timestamp ceilings in Mac VideoPacket, C# VideoProtocol and native VideoDecoder. All three now allow microseconds through Int64.max/10, safe for signed 100 ns Media Foundation conversion. First timestamp zero / subsequent increasing, packet / queue / ACK bounds remain; no per-frame task / allocation. Rebuild / restart Windows because its native DLL changed.

Tests accept just beyond 120 s, one hour and largest safe value; reject negative / invalid / nonnumeric / overflow while retaining sequence / size checks. [CMTimeConvertScale](https://developer.apple.com/documentation/coremedia/cmtimeconvertscale(_:timescale:method:)) and [SetSampleTime](https://learn.microsoft.com/en-us/windows/win32/api/mfobjects/nf-mfobjects-imfsample-setsampletime) were read November 11 UTC; an initial Apple 404 resolved via full symbol. Existing microseconds / numeric check, Xcode 27.2 / Swift 6.4.2 / target 14 remained.

`fdc8fdf` Release / default tests/eight local scenarios passed (`build/video-check-ehggmyjy`); Windows CI [42988332598](https://github.com/osmanozbk/MacBridge/actions/runs/42988332598) passed native / time-overflow / protocol / UI checks. Physical post 120-second video required the following real repeat, not CI alone.

## Fixed 180-second repeat

Same Ethernet desktop / 1080p / cap 60 / bar, macOS 27.2 / Xcode 27.2 / Swift 6.4.2, AC / Low Power Mode off; brightness / background uncontrolled. Test-only caffeinate-i-wPID-t200, no persistent changes.

180.076 s explicit stop: 8491 encoded / 8490 ACK; user Windows 8490 / 8490, proving native video beyond 120 s. Last encoded output may not have been ACKed before close. passed / manualStopRequested / restoredDisplay true, final 0 / peak 1. ACK 3.04 mean / 40.84 max ms; Windows decoder 0.38 / 35.32, queue 0.04, TLS 0.03 ms. Prior 54-second cause not proven fixed. 47.15 FPS below target, no deadline / queue expansion.

120.011-second process window: CPU 19.44%, RSS 103.70 / peak 109.45 / final 101.69 MiB; first / last 30-second mean 103.46 / 102.10. No continuous rise in this window, not 30-minute / energy acceptance. Includes Canvas; no baseline / footprint / system total. Ignored fixed JSONL / process files: build/continuous-desktop-180-fixed*; failed previous attempt remains build/continuous-desktop-180*.

## Static 60-second check

Same receiver / current code, --continuous-test --seconds=60 --static-pattern: 69 encoded / 69 ACK, explicit stop / restoredDisplay, final 0 / peak 1. Last changed-frame span 50.64 s is not wall duration. Initial / menu / cursor / system updates can create frames; keepalive packet timing was not captured.

40.012-second process window: CPU 1.175%, RSS 104.00 initial / peak→102.98 MiB. Ignored build/continuous-desktop-static-60.jsonl / -process.json. User Windows 69 / 69, decoder 0.84 / 28.35, queue 0.04, TLS 0.03 ms, but did not watch throughout. This supports reduced static work, not a before / after saving or verified uninterrupted visible image. [Later disconnect checks](disconnection-validation.md) are separate.

## December 3 daily-limit audit

User described smooth normal use and declined another long campaign. Mac UI / DisplaySession / CaptureExperiment / VideoValidationRun and Windows listener / pairing/decoder were inspected.

| Limit | Scope, not daily duration |
| --- | --- |
| 30-minute stop | Only developer --continuous-test --seconds=1800; normal durationSeconds=nil |
| 30-second local test | Developer tools, not normal Windows connection |
| 15-minute TLS probe | Diagnostic listener without video handler |
| 15-minute pairing / 90-second transaction / 10-second initial crypto | First pairing, not saved video |
| Mac preparation 10 s; Windows TLS / preface 5 s | Connection startup |
| ACK 2 s / 250 ms; queue age 250 ms / write wait 100 ms | Stall / backlog checks, not static-session timer |
| Credit 1 / encoder 2 / SCK 3 / packet 2 MiB | Memory / latency bounds |
| Health check 1 s / inter-attempt 250 ms | Existing session monitoring / backoff, no new timer |

A daily 16-total-attempt counter originally advanced even after valid saved-Mac sessions. The December 3 fix reset it only after full pinned mTLS, preserving 16 consecutive unauthorized attempts then. Twenty local authenticated reconnects, alternating simulated video failures, stayed listening; 16 pre-TLS closures did not reach video and released the port. An initial test flooded backlog / reset; sequential waiting corrected the test. Not 20 physical Windows cycles. Cross-build zero warnings / errors.

Sources December 3: [cancelable accept](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcplistener.accepttcpclientasync?view=net-10.0), [ClientCertificateRequired](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.clientcertificaterequired?view=net-10.0): callback / clientAccepted / RemoteCertificate required before reset / video. Windows CI [47115310432](https://github.com/osmanozbk/MacBridge/actions/runs/47115310432), `9896838`, passed reconnect / rejection / native / WPF / protocol / pairing/layout. No new user-screen session; running old binaries required later restart / update.

## December 4 unauthorized-attempt hardening

The remaining 16-consecutive-unauthorized limit let a LAN client stop daily readiness until user intervention. Daily video terminal quota was removed; one active connection, requested backlog 1, handshake 5 s / inter-attempt 250 ms remain. Timed TLS diagnostics retain 16 attempts. Earlier results describe their historical behavior.

Regression: 10 pre-TLS closures plus 10 invalid TLS inputs still allow the pinned Mac to connect, and cancellation releases the port. Localhost does not replace real Windows / GPU acceptance. Developer timers remain appropriately bounded and separate from daily actions.
