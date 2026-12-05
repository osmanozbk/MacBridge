# Persistent pairing and mutual TLS — 0.1.3

Historical November 6, 2026 record. Current first identity is created in the Mac app; builds now use `.noindex`, and Windows packages are self-contained. See [current packaging](installation-release.md) and [easy pairing](easy-pairing.md). The manual fingerprint flow below remains developer diagnostics, not normal onboarding.

The earlier one-way TLS probe passed. Version 0.1.3 added two-way identity checks without video / audio. Local mTLS and a real Mac→Windows laptop connection passed; Windows app / OS-restart persistence and all new WPF states were not yet accepted.

## Manual flow used then

Close Windows, `git pull --ff-only`, then `dotnet run --project windows/MacBridge.Receiver.csproj -c Release`. Compare / save Windows' persistent SHA-256 on the Mac and Mac's fingerprint on Windows, with explicit confirmation on both. This identity differs from earlier ephemeral probes. Select local IPv4 and start TLS diagnostics: 15 minutes, one active connection, five-second handshake, 16 attempts, cleanup on stop / close.

```sh
open -n -W build/MacBridge.app --stdout /tmp/macbridge-paired.jsonl --args --probe-paired --host=WINDOWS_LOCAL_IP
cat /tmp/macbridge-paired.jsonl
```

Replace the placeholder with private IPv4; require passed: true. No CLI fingerprint is supplied: saved Keychain trust is mandatory. Old one-way --probe-receiver is not accepted by the normal paired listener. IP is an address, not identity; changing IP does not require new trust if the certificate is unchanged. Stop / refresh the listener for a new address. Changed identity never silently falls back.

Forget removes local peer authorization, not the local private key; remove trust on both devices to forget both directions. Windows requires stopping first. Mac forgetting affects subsequent connections; the then-current diagnostic finished within ten seconds. Continuous video did not exist yet.

## Storage and validation

Windows stores a P-256 / SHA-256 / serverAuth one-year identity in CurrentUser certificate / key storage, friendly name `MacBridge Receiver TLS v1`, without Exportable or root-store installation. Missing / unusable existing key storage fails instead of silently generating a replacement. Public Mac trust is a versioned, local-certificate-bound `%LOCALAPPDATA%\MacBridge\trusted-mac.json`, atomically replaced in the same folder and limited to 4096 bytes on read. It contains no secret / password; user-profile permissions, not a claim of DPAPI secrecy, protect it. Same-account compromise is outside scope.

Mac identity / trust use Keychain, querying only app-owned service names / persistent identity references. Other certificates are not scanned and code-signing keys are not reused for TLS. System roots remain unchanged. The development import used default macOS Keychain access; Data Protection Keychain / distribution entitlement acceptance was not completed. Automatic expiry / key-loss recovery after one year was not implemented.

Windows requires more than ClientCertificateRequired: constant-time full saved SHA-256 comparison, dates / clientAuth and platform chain validation anchored only to the matching leaf. Successful callback plus RemoteCertificate presence is required after handshake, before sending MBP2. Mac requires the saved Windows pin and Apple SSL policy for fixed `macbridge.receiver.local`; issuer fetching is disabled, the self-signed leaf is connection-local, TLS ≥1.2 and resumption off on both sides. The TLS handshake proves key ownership; four response bytes alone do not.

The one-way server remains test-harness-only. `--probe-receiver --mutual` with an explicit pin tests a fixed response, writes no permanent trust and sends no image.

## Historical Mac identity helper

No Swift X.509 runtime package was added. A .NET 10 BCL development helper generated clientAuth identity and piped encrypted PKCS#12 only through signed MacBridge stdin. PFX / password did not enter argv, environment, stdout or temporary files; immediate erasure of all managed string copies is not claimed. It was not a production first-run flow or app runtime dependency.

```sh
sh scripts/build-macos.sh
dotnet run --project tools/ProvisionMacIdentity -c Release -- "$PWD/build/MacBridge.app/Contents/MacOS/MacBridge"
```

Provisioning this Mac succeeded; repeating refuses replacement. --tls-identity reports only the public fingerprint. Any authentication stays in macOS, never chat / code. Ad-hoc update / key-access stability is not guaranteed. The app-native identity flow later replaced this setup requirement.

## Executed checks

Mac signed Release and Windows win-x64 Release; local .NET correct / wrong / missing client certificate, wrong server, correct-after-rejection and cancellation / port release; public trust reopen / local-binding / forget and serverAuth-instead-of-clientAuth rejection; Swift fingerprint length / Unicode / oversize / private IPv4 / port / mixed-mode bounds; real signed Mac + Keychain + local .NET correct / wrong / correct pin without production trust changes. Mac pairing UI invalid input / confirmation / cancel were inspected through AX / screenshots, with identity stable after relaunch. Complete light / dark / VoiceOver and real Windows CNG / Schannel persistence were still separate.

```sh
dotnet run --project tests/ReceiverProbeChecks -c Release
swift test --package-path macOS -c release --filter 'PairingStoreTests|ReceiverProbeOptionsTests'
python3 scripts/check-tls-probe.py --mutual
```

No continuous scan / heartbeat / timer was added; idle has no video capture / encode. Identity loads after initial creation. No new CPU / RAM / battery saving was measured.

Sources read November 6: [SecPKCS12Import](https://developer.apple.com/documentation/security/secpkcs12import(_:_:_:)), [identity import](https://developer.apple.com/documentation/security/importing-an-identity), [persistent refs](https://developer.apple.com/documentation/security/ksecreturnpersistentref), installed SecItem.h, [ClientCertificateRequired](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.clientcertificaterequired?view=net-10.0), [CustomRootTrust](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.x509certificates.x509chaintrustmode?view=net-10.0), [AllowTlsResume](https://learn.microsoft.com/en-us/dotnet/api/system.net.security.sslserverauthenticationoptions.allowtlsresume?view=net-10.0), [SwiftUI alert](https://developer.apple.com/documentation/swiftui/view/alert(_:ispresented:actions:message:)-6awwp) and [HIG alerts](https://developer.apple.com/design/human-interface-guidelines/alerts). Target macOS 14 / .NET 10 retained, no obsolete SecAccess ACL / new preview package. Confirmation is user-initiated with cancel; no startup modal.

## Real two-device result

The user supplied and explicitly trusted the persistent Windows fingerprint; the Mac UI confirmed Keychain storage. First attempt timed out and is not success. After receiver readiness, signed --probe-paired to 192.168.1.15: 54433 passed with empty stderr using saved trust, no CLI pin. Normal Windows required the approved Mac certificate; MBP2 arrived. Real Windows TLS / mutual authentication worked in this run, without copying keys / certificate payloads / pins into the repository or sending screens / audio.

Restart persistence, forgetting / rejection, sleep / disconnect, other Windows versions, video / decoder and energy remained open. On November 7 the user rejected manual SHA-256 copying for product UX; [easy-pairing research and later implementation](easy-pairing.md) followed, with Mac resources still primary.
