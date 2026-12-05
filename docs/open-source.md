# Open-source preparation — December 4–5, 2026

The main project uses MIT. This record covers review, fixes and publication checks, not a guarantee of hardware compatibility, vulnerability freedom or production readiness. [Current limitations](work-plan.md).

## Review and changes

Starting revision 5f08187: Mac / Windows sources, Objective-C / C++ bridges, pairing, transport, build/package tools, tests and docs were reviewed, including an independent read-only security review and separate finding validation. Entire upstream dependencies and OS decoder internals were not audited. Daybreak was unavailable on the user's plan; these are local review results.

- **Low severity, receiver availability:** 16 unauthenticated attempts could stop a waiting daily Windows listener. Removed its terminal quota while retaining one active connection, five-second TLS handshake, requested backlog and 250 ms attempt delay. No screen disclosure / mTLS bypass was found; active streams were not interrupted through this path. Continuous availability under a sustained LAN attack is not promised.
- **Package correctness:** replace Python assert guards, which disappear under -O, with explicit refusal of foreign / debug-profile bundles. This was not classified as a remote vulnerability.
- **Code cleanup:** remove comments repeating obvious code; retain concurrency / lock-order / private ABI / certificate / protocol rationale. Fix Windows pairing indentation without changing media / queue / FPS policy.
- **Build inputs:** pin four source archive SHA-256 values, recorded / compared against cached archives. This is not publisher signature verification or proof of safe dependencies. Protoc version / published checksum unchanged.
- **Open-source files:** MIT, contribution / security guidance and packaged main license, preserving upstream notices. Ignore Python caches / .env.* except .env.example, plus certificate / CSR / provisioning / private-key formats. No Keychain export was used for scanning.
- **First Mac identity:** 0.1.9 replaced the .NET developer setup prerequisite with existing local BoringSSL creation inside the app, preserving existing identity. [Packaging](installation-release.md).
- **Language:** 0.1.10 defaults both apps to English, offers Turkish and translates current / historical docs to English. Dated measurements retain their numbers and limitations. [Localization](localization.md).

## Security and regression evidence

The listener regression failed on old code with “Unverified clients stopped the daily listener.” Fixed code rejected ten pre-TLS closures plus ten invalid TLS messages, then admitted the pinned Mac; cancellation released the port. Other .NET checks covered IPv4, wrong / missing client, wrong server pin, mTLS, trust binding / forget, timeout and cleanup. Framing / timing checked fragmented reads, partial EOF, preallocation sizes, sequence / time / reserved / NAL / SPS / PPS / IDR.

Initial Swift run: 37 registered / 14 suites, 15 opt-in skipped, 22 passed. Native UKEY2: 20 synthetic comparison / approval / encrypted exchange / replay / input sessions; expected upstream replay error lines accompany a successful exit. Initial Python six tests: four passed, two opt-in installs skipped; both new -O package checks detected the old missing guards. Mac signed Release / license contents and Windows cross-build passed. Windows CI [47370029861](https://github.com/osmanozbk/MacBridge/actions/runs/47370029861), 1718bed, passed native / WPF, Schannel regression, UKEY2 / framing, DNS-SD, geometry / keyboard and export / invalid-window checks, not physical GPU streaming.

Initial sandbox Swift / crypto / signature checks lacked system-service / cache access; rerunning in the authorized development context passed without changing trust settings. Upstream Protobuf policy / UKEY2 nodiscard / duplicate-library warnings remain; the whole native build was not warning-free. Later C# whitespace-only changes were compared without whitespace to verify unchanged behavior.

## Limited advisory review on December 4

Published [UKEY2](https://github.com/google/ukey2/security/advisories) and [Abseil](https://github.com/abseil/abseil-cpp/security/advisories) advisory lists were empty, not proof of no unknown issue. Declared affected ranges in [Protobuf C++ JSON](https://github.com/protocolbuffers/protobuf/security/advisories/GHSA-h5g9-ghrj-76p5) and [memory consumption](https://github.com/protocolbuffers/protobuf/security/advisories/GHSA-8gq9-2x98-w8hf) excluded pinned GOOGLE_PROTOBUF_VERSION=7036002 (7.36.2). The app uses binary libprotobuf-lite. This is not complete SCA / source auditing. [BoringSSL policy](https://boringssl.googlesource.com/boringssl/+/HEAD/SECURITY.md) refers to Chromium reporting; no blanket clean result follows.

## History and publication

An initial 630 historical file versions, then all 711 reachable branch / tag blobs plus tracked working sources were scanned for PEM private-key and GitHub / OpenAI / AWS / Slack token patterns, with no matches. This does not cover every secret format or validate tokens against external services. Public certificate fingerprints are not private keys.

Existing history contains author emails, local user paths, private LAN IPs and device names. These are not internet access credentials, but publication exposes them. Removing text in a new commit does not remove old versions. History / branches were not rewritten / deleted. The canceled browser experiment remains on codex / browser-receiver-experiment, inactive on main; publishing this repository also exposes that branch / tags and relevant GitHub records.

The initial visibility command was rejected by automatic approval review because exposing the entire existing history required explicit risk-aware authorization. On December 5 the user approved proceeding after the history/branch/email/local-path disclosure explanation. The normal visibility command then succeeded and GitHub reported PUBLIC. No history or branch was deleted to bypass the earlier decision.

## Final pre-publication checks

MIT text unchanged. UKEY2 / Protobuf / Abseil / BoringSSL / utf8_range notices matched pinned sources and the Mac bundle. The additional .NET redistribution correction is below. A prior Markdown check found all 219 local targets; translations require a fresh link / anchor check.

Later pre-localization Swift: 38 registered, 23 passed, 15 opt-in skipped, including in-memory new-identity import without user-Keychain writes. Python seven checks: five default plus two separately enabled temporary installs all passed; installed user app unchanged. Native UKEY2 20 sessions and .NET partial reads / sizes / time / sequence / NAL, 20 authorized reconnects, readiness after 20 unauthorized clients, cancellation / port release passed. Localhost does not run native Windows GPU decoding.

Windows CI now runs on pull requests targeting main, retaining read-only permissions without signing accounts / private keys. Media / TLS / lifetimes were reviewed again; rationale comments retained. The notarized 0.1.9 artifact was not changed by that review. Localization created a separately signed / notarized 0.1.10 artifact, rather than reusing its ticket.

## Windows runtime license correction

An artifact inspection found .NET / WPF / apphost notices missing although main MIT / UKEY2 notices were present. CopyDotNetNotices now copies actual SDK-resolved runtime package texts under licenses / dotnet; no manually written runtime version / license. Packaging / install tests require the runtime license / third-party notices and WPF license. Resolved 10.0.9 apphost texts were byte-identical to runtime texts, so duplicates are not copied.

The first Windows attempt failed because SDK-installed apphost lacks NuGet-directory metadata. The target now uses runtime packs only. Local self-contained publish with empty apphost metadata and byte comparisons passed. Sources: [.NET runtime MIT](https://github.com/dotnet/runtime/blob/main/LICENSE.TXT), read December 4, installed Microsoft.NET.Sdk.FrameworkReferenceResolution.targets metadata and original NuGet notices. No media / TLS runtime or Mac change.

Windows CI [47401588473](https://github.com/osmanozbk/MacBridge/actions/runs/47401588473), 9e6a56c, passed native / WPF self-contained publish, pairing/protocol, geometry / keyboard, required-license Setup / ZIP and clean install / reinstall / uninstall. Separate SDK-cache-migration opt-in steps were disabled. Localization CI [47408170188](https://github.com/osmanozbk/MacBridge/actions/runs/47408170188), 56d29b9, also passed, including Turkish satellite deployment. Neither is real user GPU / text acceptance.

## Remaining limits

Other Windows GPU / DPI conditions, earlier Ethernet failure, physical sleep / permission withdrawal and controlled sustained energy / battery remain open. Mac Developer ID / notarization passed; Windows is unsigned. No independent security certification or exhaustive current dependency audit is claimed.

## Localization completion — December 5

All 47 tracked Markdown files are English; 229 local links and anchors passed validation. Historical measurements were checked for preserved values, with decimal commas converted to English notation where applicable. Turkish is retained only for translation resources, the language label and character fixtures.

The final Swift run registered 41 tests: 25 passed, 16 opt-in skipped. .NET localization/video timing/framing passed. Six default Python checks passed and both real signed-bundle temporary installation tests passed separately. Shell syntax and diff whitespace passed. A final build caught the legacy identity helper's missing shared localization dependency; its project now includes the helper and neutral resource table, and builds with zero warnings/errors without provisioning any key.

The 0.1.10 Mac app and DMG were Apple Accepted with issues:null; deep/strict signatures, stapled tickets, ZIP languages/version and manifest hashes passed. Gatekeeper accepted Notarized Developer ID. The installed user's app was not replaced during these checks. No new hardware streaming, battery or Windows GPU test was performed; the successful localization Windows CI is recorded above.
