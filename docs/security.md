# Security and privacy

This document covers the current native Mac sender and Windows receiver. The cancelled browser experiment is not on `main`. Report vulnerabilities through [SECURITY.md](../SECURITY.md).

## Threat model

Protected assets are virtual-display content, persistent device keys, peer trust records and application resources. The LAN is not assumed trustworthy. A network participant can spoof discovery advertisements, connect to listening ports or send malformed data. A compromised operating system and physical viewing of the display are outside this protection.

The app does not expose an internet port. It has no UPnP, cloud service, telemetry or remote updates. The Windows listener opens on a selected private IPv4 address after user action. No firewall rule is added automatically. A private-IP check is not authentication.

## Discovery and first pairing

DNS-SD is only discovery. Advertised names, IPs and fingerprints are not proof of trust. Mac discovery runs while Add display is open; result count and metadata sizes are bounded.

First pairing uses the local UKEY2 component on TCP 54434. Compare the six-digit code and explicitly approve it on both screens. Certificates travel through UKEY2's encrypted channel. Trust is not saved until the encrypted completion receipt arrives. The number is not a TLS key or access token. Private identity keys are never sent to the peer.

Windows pairing listens for at most 15 minutes, a selected pairing session lasts at most 90 seconds, and the initial cryptographic handshake has 10 seconds. The Mac pairing operation is limited to 90 seconds. Messages are limited to 16 KiB before body allocation. See [component boundaries](../pairing/README.md) and [pairing development](easy-pairing.md).

## Normal video connections

Video uses pinned mutual TLS on TCP 54433. The Mac checks the saved Windows leaf certificate's SHA-256 digest and platform SSL policy. Windows checks the saved Mac certificate's pin, validity and client-auth policy. Platform trust grants custom trust only to the approved leaf; the system trusted-root store is unchanged. Network certificate downloads are disabled. No callback bypasses identity validation.

Before entering the video handler, mTLS must succeed, followed by fixed-profile validation and a decoder-ready response. A changed certificate is not accepted silently and requires pairing again. Seeing the correct pin in discovery alone does not authorize video.

The normal receiver has no total duration or connection-count quota. Rejected attempts cannot permanently stop readiness. One connection is handled at a time, with a `Start(1)` backlog request, five-second TLS handshake and cancellable 250 ms delay between attempts. These bounds do not guarantee uninterrupted availability against sustained LAN flooding. Developer TLS diagnostics are separately limited to 15 minutes and 16 total attempts.

## Identity storage and forgetting

Mac identity and peer trust live in Keychain. Windows private keys live in the CurrentUser certificate / key store; public peer-pin metadata is in LocalApplicationData. A peer record is bound to the local identity's pin, and a record belonging to another local identity is rejected. Expired identities are not silently regenerated.

One peer identity is saved at a time. New pairing replaces the previous record. Forgetting removes trust, not the private key or OS permissions. The saved pin is checked again on subsequent connections. Writes across two devices are not atomic; a save failure on one side can require pairing again.

Language preferences are separate nonsensitive settings: `appLanguage` in Mac UserDefaults and `MacBridge/language.json` in Windows LocalApplicationData. They do not authorize a device or change certificates.

## Data and resource boundaries

The [MBV1 protocol](video-stream.md) checks version, type, length, sequence and timestamps. An H.264 access unit is at most 2 MiB; length is checked before body allocation. Partial headers / bodies, unknown NAL types, invalid SPS / PPS / IDR and invalid sequence / time values are rejected. The native decoder separately checks size / time and 1080p output, and bounds its output loop.

The sender holds one frame credit and one latest pending raw surface. ScreenCaptureKit queueDepth is 3; the encoder allows at most two in-flight frames. The Windows decoder channel holds at most two frames. No unbounded work or UI task per frame is created. The first frame acknowledgement has two seconds; subsequent frames have 250 ms. These are stall limits, not a session-duration quota.

## Capture, permissions and lifetime

Normal connections capture only the app-created virtual display. Empty / main-display IDs, missing displays, mirroring and unexpected size are rejected. There is no fallback to the physical main display. No image / audio file is produced and no audio is captured. Keyboard / trackpad input stays on the Mac, so Accessibility or Windows input-injection permission is not needed.

Screen recording permission is requested from macOS after explicit user action. Code does not edit TCC databases, security settings or other apps' permissions. Signing changes can require permission again. Ad-hoc signing is not a substitute for Developer ID / notarization or a stable distribution identity.

Lock, sleep, inactive sessions, display changes and disconnects stop acceptance of new frames and clean up the connection, encoder, capture and virtual display. Streaming does not resume automatically. Real lock and Ethernet-disconnection tests were performed. Physical sleep / wake, permission withdrawal and crashes across all OS releases are not accepted as verified. Some lock notification names are undocumented and are not an authentication boundary. [Lifecycle](session-lifecycle.md), [remaining checks](work-plan.md).

## Diagnostics and verification limits

Developer tools are hidden normally. `MACBRIDGE_DEVELOPER_TOOLS=1` is a UI preference, not a security boundary. An explicitly started timed local capture experiment is the developer exception to not capturing without a receiver. Synthetic CLI tests have their own bounds. The identity import helper accepts private material on stdin, never argv or a disk file.

Default logs do not contain pixels, private keys or user screen content. Error / local measurement reports can still contain device names, IPs and local paths; review them before sharing. Build outputs and raw measurements stay out of Git. Packages include dependency notices; the main project's MIT license does not replace upstream licenses.

The December 4, 2026 source review fixed rejected attempts stopping the normal receiver. The review did not audit platform decoder internals or all upstream dependencies and is not a security guarantee. Historical measurements and current status are distinguished in the [open-source review record](open-source.md).
