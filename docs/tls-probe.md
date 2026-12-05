# TLS probe history — November 6, 2026

Version 0.1.2 was connection diagnostics only: no screen / audio / commands / user data and no mutual device authorization. Current normal connections instead use [persistent pairing](pairing.md) and [easy pairing](easy-pairing.md).

## Historical probe contract

Windows selected one local IPv4 and TCP 54433, not all interfaces. Limits: 15 minutes, 16 attempts, one active connection, five-second handshake; Stop / close canceled and cleaned up. The app did not add firewall rules or disable the firewall; any Windows prompt was for the user to assess on their private network.

Each listener start generated a new certificate / SHA-256 transferred through trusted chat for explicit verification, not silent TOFU or persistent pairing.

```sh
open -W -n -a "$PWD/build/MacBridge.app" --stdout "$PWD/build/receiver-probe.jsonl" --args --probe-receiver --host=RECEIVER_LOCAL_IPV4 --fingerprint=64_HEX_CHARACTERS
```

Private RFC1918 IPv4 or test loopback only; default 54433. Exact pin plus Apple SecTrust SSL hostname / IP policy is required, with only that matching leaf as a connection-local anchor and no issuer network fetch / system-root changes. TLS≥1.2; expected response exactly four bytes MBP1, four-byte buffer, total 10-second deadline. JSON reports outcome and app exits without a display. NSLocalNetworkUsageDescription permits the OS prompt; no TCC database modification.

Windows BCL CertificateRequest created ECDSA P-256 / SHA-256 self-signed serverAuth / digitalSignature identity, local DNS / IP SAN and one-day lifetime. To address Schannel ephemeral-key restrictions, in-memory PFX loaded with UserKeySet, not PersistKeySet / Exportable / machine store. No PFX file, import buffer cleared; zero disk traces after crashes were not claimed. Mac test servers used generated keys directly, not Schannel.

The diagnostic Windows server accepted any TLS client for fixed response only, never authorized video. Two-way trust / storage / forget / framing / queues / lifecycle were prerequisites before video; no custom PIN / encryption protocol.

## Local checks and first failed LAN attempt

Windows win-x64 Release build/publish: zero warnings / errors, new WPF UI not yet visually accepted. Swift rejected missing / invalid / Unicode pins, duplicate host, public IP, port 0 and mixed capture mode. .NET source-linked checks covered private IPv4 bounds, encrypted response and wrong pin without a test package. Signed Mac Network.framework→local .NET passed correct pin and rejected a one-digit mismatch; server closed; strict code signature passed. These are not Schannel / physical-device acceptance. Hostname / expiry / malformed / truncated response / timeout integration cases remained open.

The first real target returned Network is down despite separate TCP success / active route and Local Network shown enabled; permission was not changed. That was not TLS success. NWConnection.waiting was changed to wait within the existing 10-second deadline rather than fail immediately; ready clears stale waiting error, failed / deadline closes, without perpetual retry. The user reported the old 0.1.1 two-minute listener had expired; without a fresh pin, no success was claimed.

## Mac diagnostic completion

While Windows work was paused, shared finalization preserved specific pin / trust errors across failed / receive / timeout paths. Mismatch and matching-pin-but-policy-rejected errors became distinct; no certificate / key payload logging. Success additionally requires actual pin / SecTrust validation on the same connection. Resumption was disabled to force fresh validation, without claiming it caused the original failure. Async probe lifetime is retained through completion; callbacks / deadline share one serial queue.

```sh
sh scripts/build-macos.sh
python3 scripts/check-tls-probe.py
swift test --package-path macOS --configuration release --filter ReceiverProbeOptionsTests
```

Python 3 / .NET 10 are development tools, not app runtimes. The test server binds only 127.0.0.1: 54434; script closes its own process, not unrelated apps / Windows. Ignored raw reports: build/tls-probe-check-*. Correct / wrong / correct pin all passed expected outcomes, option tests/build/signature passed, no listener remained on 54434. Real LAN success still awaited the user at that point.

## Windows 0.1.2 lifecycle update

The user authorized both-platform source changes and Windows pull testing. One ListenDuration constant now defined 15 minutes / UI wording; five-second handshake / 16 attempts / single connection unchanged. Closing temporarily cancels normal closure, cancels / awaits server cleanup and dispatches final Close, avoiding reentrant Close from Closing even when await completes synchronously. Only progress for the current CancellationTokenSource can update UI, preventing stale identity overwrite. Stop shares cleanup; manual address refresh requires listener off.

Local .NET added cancellation with an open TCP client, port release and same-port restart / new certificate. Final win-x64 Release publish, those checks, signed Mac correct / wrong / correct pin and ZIP integrity passed. Actual 15-minute elapsed waiting and Windows UI close / refresh were not tested. No target attempt before the laptop's new IP.

## Real Mac→Wi-Fi laptop success

The user supplied current local IPv4 / pin. Signed --probe-receiver to 192.168.1.15: 54433 returned `{"passed":true,"type":"receiver-probe"}`, empty stderr. Earlier desktop failures remain failures. This verifies full pin / Apple SSL policy and expected MBP1 over the real Windows TLS path, without plaintext fallback, pin publication or root changes. No screen / audio / display. Windows did not authenticate the Mac in this probe; pairing/video/latency/energy remained open. Windows version / GPU / scale were not inferred; negotiated TLS version was not logged, though both configured minimum 1.2.

Version 0.1.3 subsequently made the normal Windows listener use persistent identity and approved Mac mTLS; pins no longer changed each start. [Pairing record](pairing.md).

## Sources read November 6, 2026

[Apple local TLS identity](https://developer.apple.com/documentation/network/creating-an-identity-for-local-network-tls), [TLS resumption](https://developer.apple.com/documentation/security/sec_protocol_options_set_tls_resumption_enabled(_:_:)) (macOS 10.14+, target 14), [SslStream troubleshooting](https://learn.microsoft.com/en-us/dotnet/core/extensions/sslstream-troubleshooting), [X509KeyStorageFlags](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509keystorageflags?view=net-10.0), [X509CertificateLoader](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509certificateloader.loadpkcs12?view=net-10.0), [Window.Closing](https://learn.microsoft.com/en-us/dotnet/api/system.windows.window.closing?view=windowsdesktop-10.0), [cancelable AcceptTcpClientAsync](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcplistener.accepttcpclientasync?view=net-10.0). Existing macOS 14 / .NET 10 targets retained without preview API / new package. Closing is cancelable but reentrant Close prohibited; shutdown / logoff differ.
