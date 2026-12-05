# First connection with numeric comparison

Development record beginning November 7, 2026. The user chose matching short-code approval over QR / link transfer. Later real-device evidence is below; earlier research is retained as history, not an implemented alternative.

## Implemented flow

1. Windows **Pair with Mac…** advertises / listens for up to 15 minutes.
2. Mac **Add display…** discovers only while its sheet is open.
3. Select Windows, compare the same six digits on both screens and approve. No typing / copying. Total request deadline 90 s, initial UKEY2 exchange 10 s.
4. Both approvals allow identity exchange through UKEY2 / D2D and saving in existing trust stores. Windows opens video reception.
5. Mac observes the new receiver-ready advertisement and completes the first connection once, without periodic polling. At the initial implementation stage video was still a 30-second experiment; later daily sessions have no duration quota. Subsequent saved-identity connections skip code comparison but still verify real video mTLS.

Manual fingerprints remain hidden diagnostics. Identity changes do not automatically create trust; replacing the saved device is explicit. Permission denial, blocked mDNS and real Windows firewall behavior need physical tests. Advertisements are discovery data, never trust proof.

Google's local UKEY2 C++ component was tried under the user's conditional approval because there was no shared native comparison state machine. No account / cloud / Nearby SDK. [Pinned sources / licenses](../pairing/README.md). Mac loads it for first pairing only, with no continuous video / idle crypto work. BoringSSL process / thread callbacks require RTLD_NODELETE after first use; sessions / connections close, but code is not promised to unload. Decision follows installed dlfcn.h / dlopen(3) and pinned BoringSSL sources. Actual incremental app RSS after first pairing was not measured.

## Executed checks

Mac C++ / BoringSSL / Protobuf / Abseil Release produced ~1.8 MB dylib with Apple system dynamic dependencies only. Twenty UKEY2 sessions and 256 malformed packets checked comparison / commitment integrity, no encrypted channel before approval, D2D identity data, replay and size limits. C# binding / framing covered invalid size / truncation / rejection / wrong role / cancel. Real Swift↔C# loopback TCP matched codes / exchanged temporary certificates / checked Mac policy / encrypted receipts without permanent trust writes.

[Windows CI 42370132197](https://github.com/osmanozbk/MacBridge/actions/runs/42370132197) passed MSVC / native / WPF, UKEY2 / C# bounds, actual Windows DNS-SD advertise / remove / cancel and F11 / Esc geometry. An initial / MD– / MT mismatch was fixed by explicitly matching Abseil static runtime; the older slow run was canceled. A same-version official SHA-256-verified protoc build tool reduced build time only.

Official sources read November 7: [NWBrowser](https://developer.apple.com/documentation/network/nwbrowser), [NWTXTRecord](https://developer.apple.com/documentation/network/nwtxtrecord), Bonjour descriptors, [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), [DnsServiceRegister](https://learn.microsoft.com/en-us/windows/win32/api/windns/nf-windns-dnsserviceregister) and construct / de-register / callback / cancel contracts. NWBrowser / TXT are macOS 10.15+; target 14, Xcode 27.2 / Swift 6.4.2 and .NET 10 retained. One cancelable sheet; ≤64 UI discoveries, private IPv4 / protocol / port / size validation.

Mac Add display empty discovery / close was inspected through AX / screenshots; not code-prompt acceptance. After closing, lsof showed no pairing dylib loaded. Separate 10.012-second sample: 0.00% one-core CPU at ps resolution, stable 88.25 MiB RSS, not zero-energy proof or an A / B. C++20-session runner:~0.02 s wall / ~0.01 s user CPU, 6.16 MiB peak RSS, not app incremental pairing/battery cost.

## 0.1.7 packaged / UI check

CI [42371431619](https://github.com/osmanozbk/MacBridge/actions/runs/42371431619) for `9b70bb7` passed native / C# pairing bounds, real Windows DNS-SD, F11 / Esc and code-dialog Esc rejection. Screenshot showed text / six digits / two buttons without clipping.

The [win-x64 artifact](https://github.com/osmanozbk/MacBridge/actions/runs/42371431619/artifacts/13574021397) was downloaded: EXE / Video DLL / Pairing DLL PE x64, eight-file ZIP integrity and licenses including utf8_range verified. Repacked local ZIP 1,021,744 bytes; artifact retention 7 days. That historical package required .NET 10 x64 Desktop Runtime, no C++ / CMake at runtime. Current packages are self-contained. These checks do not replace two-device discovery / approval. Later Mac-only changes concerned image lifetime and one-shot connection after ready; Windows binary sources were unchanged since that CI.

## Real two-device acceptance — November 7

The user pulled current source, completed initial native build and explicitly confirmed automatic Windows discovery without copied IP / fingerprint; identical codes approved on both; video connected automatically. No frame / resource / energy / latency measurements were collected. The same day, Windows Stop→Start receiver followed by Mac Add display→saved device reconnected without a new code in the same app session. App / OS restart persistence, identity changes and forgetting / rejection remained separate.

## Superseded QR / link research

Before numeric comparison was selected, a proposed flow used Windows receiver startup, Mac discovery, a first-time QR or one-use link, explicit Windows approval and persistent identities. Camera access / positioning would need a non-camera link alternative; no mobile app / account / cloud was intended. This was a proposal, not shipped functionality.

Discovery via native NWBrowser / Windows 10+ DnsServiceRegister can fail across VLAN / guest Wi-Fi / multicast / firewall boundaries, so diagnostics retain manual addresses. An advertised name / fingerprint alone must never become trusted.

The research considered transferring receiver identity / address / profile plus strong random short-lived one-use authorization, binding the request to TLS and proof of Mac key ownership, keeping tokens in memory / out of logs / TXT and limiting time / attempts. It was not an audited protocol / implemented feature. Video mTLS must remain strict; token theft / replay / races / wrong-device / cancel tests would precede adoption. No custom cryptography; six digits alone cannot replace certificate verification. A password-style flow would need an established reviewed PAKE.

Limit discovery to user-opened selection / explicit reconnection; cancel on close. No IP-range probing, daemon, cloud or background scan. At most one pairing/approval. Original acceptance required no mutual SHA-256 copying, simple second connection, and separate IP / identity-change / forget / permission / expiry / token / spoofed-advertisement checks. Native Mac first identity later replaced the old .NET developer helper.

[Apple TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) was read November 7: declare Bonjour types / usage descriptions and handle macOS 15+ Local Network permission. Research did not change permissions. API sources support feasibility, not the security of an unimplemented protocol.
