# Initial-pairing component

Initial pairing uses Google's UKEY2 C++ implementation as a local, lazily loaded library. Discovery and video TLS use platform APIs; UKEY2 produces the short code compared on the two devices. No cloud service or Google Play Services is used.

- UKEY2: `10fc737aa901e873a3367e7e26b88eb01cd55d69`
- BoringSSL: `0131ae9d78e42fcc2c1811315e62410ad96d8230`
- Protobuf: `2c74169b34066ceb8ddb6b882fcb3fb32d737a55` (36.2)
- Abseil: `2065f4ded0558c6f89fee67c8e5228feb4eb960e` (20260817.0)

Sources are fetched from the official GitHub projects only at build time. CMake 3.25+ is required. Commits and source-archive SHA-256 digests are pinned; there are no automatic updates. Source-archive digests were recorded from the existing local build archives, not presented as separate publisher-signature verification. The official release digest is also used for protoc. Full license texts are copied into app packages as `ThirdPartyNotices.txt`. UKEY2 states that it is not an officially supported Google product; this integration is not presented as an independently audited product.

## Boundary

The upstream implementation handles the UKEY2 P256_SHA512 handshake, hash commitment and encrypted D2D channel. No custom pairing cryptography was written. The thin C ABI layer provides size limits, ownership, code presentation and language bridging. The first four verification bytes are interpreted as a big-endian integer modulo 1,000,000 and shown as six digits. At this commit, upstream `GetVerificationString(4)` returns 32 bytes, so the wrapper explicitly selects the first four. The upstream algorithm is unchanged.

Each device opens its D2D channel only after its own user approves. Certificate identities travel through this encrypted channel, and trust is not saved until the peer's encrypted receipt arrives. Neither video nor private keys use the pairing channel. Later video connections verify private-key possession through the existing pinned mutual-TLS path. A mismatched code, rejection, cancellation or timeout does not save trust. There is no atomic-write guarantee across two devices; a save failure on one side may require pairing again.

Discovery is an mDNS advertisement, not proof of trust. An advertised pin is only a routing hint compared with an existing record. The actual TLS certificate is checked against that pin on connection. A changed IP alone is not an identity change.

## Loading and lifetime

On the Mac, the library is loaded with dlopen only when initial pairing or missing identity setup begins. It is not loaded on the idle startup/normal capture path. Windows P/Invoke also loads it on first pairing use. There is no continuous scan or new background service. BoringSSL assembly is disabled for this infrequent setup operation; video cryptography is unaffected. CMake builds incrementally. Protoc comes from the matching official release, checked against the publisher's SHA-256 digest, and is a build tool only; it is not shipped in the app. This avoids building an unnecessary compiler on the first Windows build.

The initial Mac Release dylib was about 1.8 MB and depended only on Apple system libraries at runtime. File size alone does not establish RAM or energy cost. See [pairing validation](../docs/easy-pairing.md).

```sh
cmake -S pairing -B build/pairing-native -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0
cmake --build build/pairing-native --target PairingBoundaryChecks --parallel 4
build/pairing-native/PairingBoundaryChecks
```

Add `--config Release` for Windows multi-configuration builds. C ABI tests do not read user identities or trust stores. Swift/C# interoperability tests use temporary loopback certificates and do not write persistent trust.

Official sources: [UKEY2](https://github.com/google/ukey2), [BoringSSL](https://github.com/google/boringssl), [Protobuf](https://github.com/protocolbuffers/protobuf), [Abseil](https://github.com/abseil/abseil-cpp). These pinned source/build definitions and the upstream UKEY2 state machine/API text were read on November 7, 2026.

### Mac library lifetime

Upstream BoringSSL registers pthread_atfork and thread-local destructor callbacks on macOS (`crypto/rand/internal.h`, `crypto/thread_pthread.cc`). The first load therefore uses `RTLD_NODELETE`: session contexts are deleted and the dlopen reference is released with dlclose, but callback code stays mapped for the process lifetime. The library is not loaded before first use. Complete unloading or zero residual RAM cost after first use is not claimed. No background cryptographic work/connection remains after pairing. The installed dlfcn.h and dlopen(3) contract were read on November 7; the macOS 14 target was retained.

## 0.1.9 — first Mac identity

The local component also generates a missing initial TLS identity on the Mac only (`SenderIdentity.cpp`). It uses existing BoringSSL X.509/PKCS#12 APIs; private material and the password pass to Apple Security only in process memory. Two-sided UKEY2 approval and pinned native mTLS remain unchanged. This generation path does not run for subsequent normal connections. [Setup and verification](../docs/installation-release.md).
