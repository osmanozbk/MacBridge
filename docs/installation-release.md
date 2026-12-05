# Installation packages

Updated December 5, 2026. Package targets are Apple Silicon Mac and Windows x64. Packaged apps require no Git, SDK or terminal. The [v0.1.10 preview release](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.10) provides both platform installers, portable archives and manifests. Version 0.1.9 established packaging/signing; 0.1.10 adds English/Turkish localization and has its own Apple approval.

## Mac

The DMG contains the app, an Applications shortcut and installation notes. The ZIP also supports a per-user `~/Applications` installation. Quit the app before updating. [Installation guide](macos-installation.md).

The default build output is `build/macos.noindex/MacBridge.app`, and the local installer targets `~/Applications/MacBridge.app`. The installer removes only its own validated old build copy. It does not change Keychain identities, pairing or macOS permissions.

Initial pairing prepares a missing Mac identity inside the app. The existing BoringSSL component generates a P-256 / SHA-256, clientAuth, one-year self-signed identity. PKCS#12 passes to Apple Security only in memory, protected by a random 256-bit password. The envelope uses 3DES / PBES1 for Apple import compatibility; this is not the video's encryption algorithm. Generation runs off the UI actor. Cancellation prevents import, and concurrent first setup rechecks for an existing identity. Immediate erasure of every managed-memory copy is not guaranteed. Expired-identity renewal / recovery remains a separate maintenance task.

```sh
sh scripts/build-macos.sh
python3 scripts/install-macos.py
python3 scripts/package-macos.py
```

The last command packages an existing build; it does not upload or notarize it. A local development signature is not a distribution signature. `MACBRIDGE_APP_PATH` optionally selects a fresh build/package/notary source, useful if macOS protects an already signed artifact from replacement. Pass the same path explicitly to the installer's `--source` option.

### Developer ID and notarization

```sh
MACBRIDGE_SIGNING_IDENTITY='Developer ID Application: NAME (TEAM_ID)' sh scripts/build-macos.sh
sh scripts/notarize-macos.sh MacBridge-Notary
```

The signing script accepts an identity name or SHA-1 and resolves it through Keychain. Developer ID builds use hardened runtime and an Apple timestamp. Private keys stay in Keychain.

Prepare a notary account once in your own Terminal:

```sh
xcrun notarytool store-credentials MacBridge-Notary --apple-id APPLE_ACCOUNT_EMAIL --team-id TEAM_ID
```

Replace placeholders with your account details. Omit `--password`: the tool prompts securely for an [app-specific password](https://support.apple.com/en-us/102654). Do not use the main account password or put credentials in shell history, the repository or chat.

The notary script submits a ZIP of the app, staples its ticket and validates it. It rebuilds the packages, submits the DMG, then updates the manifest after validating the DMG ticket. `--notarized-app` refuses to produce approved installation notes without a valid app ticket. Both language tables are required for 0.1.10 packages. A later different binary needs new notarization.

Source: [Apple command-line notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), read December 4, 2026. The SDK and macOS 14 deployment target were not changed.

### Verified 0.1.10 package

- App submission `3b788d79-8bc0-472f-ae90-43755ae54b9b`: **Accepted**, `issues: null`.
- DMG submission `0b383247-4369-4756-96f4-5da5b0f9927a`: **Accepted**, `issues: null`.
- Both tickets were stapled and validated. Extracted ZIP version, English/Turkish tables, deep/strict signature and ticket passed. Final hashes/sizes matched the `notarized: true` manifest.
- Gatekeeper returned `accepted`, source `Notarized Developer ID`, on this Mac. Two temporary installation/reinstallation/foreign-target checks passed without replacing the installed user app or changing security settings.
- ZIP: 2,003,922 bytes; DMG: 2,016,955 bytes. Outputs: `build/distribution/MacBridge-0.1.10-macOS-arm64.dmg`, matching `.zip` and `.json`.

Local reports: `build/localization-notary-app.json` and `build/localization-notary-dmg.json`. First downloaded installation/permission flow on another clean physical Mac remains separate. This build used `MACBRIDGE_APP_PATH` to preserve an existing protected 0.1.9 artifact.

### Earlier verified 0.1.9 package

- App submission `c603c446-1531-4a82-bbf1-f4b0d7a1e9c2`: **Accepted**.
- DMG submission `b2b360de-1718-48a7-9a0a-26c28ee46603`: **Accepted**.
- Both Apple reports had `issues: null`, saved locally as `build/notary-app-result.json` and `build/notary-dmg-result.json`.
- App / DMG staple and validate passed. The ZIP was extracted to a temporary folder; the contained app's strict / deep signature and ticket passed validation.
- Final DMG / ZIP hashes and sizes matched the manifest, with `notarized: true`.
- Gatekeeper's execution assessment returned `accepted`, source `Notarized Developer ID`, on this Mac. Security settings were not changed.

Outputs are `build/distribution/MacBridge-0.1.9-macOS-arm64.dmg`, matching `.zip` and `.json`. A downloaded package's first installation / permission flow on another clean physical Mac was not tested. The daily installed app was not changed during notarization verification.

## Windows

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

The script publishes self-contained x64 and uses NSIS 3.11+ for Setup and a portable ZIP. The .NET runtime, native DLLs, MIT and upstream notices are included. Embedded .NET / WPF notices are copied from the actual resolved runtime packages into `licenses/dotnet`; packaging rejects missing required licenses. At the resolved 10.0.9 version, apphost license / notice texts are byte-identical to runtime copies, so they are not duplicated. No WPF trimming or Native AOT is used. Bundled .NET security updates require a new app package; updating the system .NET installation does not update the bundled runtime.

Setup installs to `$LOCALAPPDATA/Programs/MacBridge`, with a Start menu shortcut and HKCU uninstall entry. It requires no administrator access or system service and adds no firewall rule. Updating means reinstalling to the same path; there is no atomic rollback. The uninstaller deletes only shipped files, preserving unknown files and pairing.

The 0.1.9 outputs are `MacBridge-0.1.9-win-x64-Setup.exe`, portable ZIP and SHA-256 / size manifest. The equivalent 0.1.10 names carry the language update. Setup / EXE remain unsigned; SmartScreen / Smart App Control acceptance is not guaranteed. The installer offers English and Turkish, and the app's Turkish satellite assembly is a required payload file.

[CI 47375865096](https://github.com/osmanozbk/MacBridge/actions/runs/47375865096), `a531bd2`: native / WPF self-contained publish, NSIS packaging and temporary-space-containing-path installation / reinstallation / uninstallation passed. An unrelated file was preserved. Schannel, pairing, DNS-SD and WPF geometry / keyboard checks passed too. Real user-device installer visuals and GPU streaming were not rerun for that package work.

Final 0.1.9 Windows validation: [CI 47401588473](https://github.com/osmanozbk/MacBridge/actions/runs/47401588473), `9e6a56c`, passed native / WPF publish, pairing/protocol, WPF geometry / keyboard, required-license Setup / ZIP and clean install–reinstall–uninstall. The separate opt-in SDK-cache migration steps were disabled. This was not a real user-device GPU / text-quality test.

## Other local checks

The new Mac identity was opened in memory with SecPKCS12Import. ClientAuth acceptance, serverAuth rejection and wrong-password rejection passed. The test does not write the default Keychain and uses a macOS 15+ memory-only API; the product target remains macOS 14. Native input boundaries and 20 synthetic UKEY2 sessions passed.

Two actual temporary per-user installation checks, foreign-bundle / debug-signature guards and signature / file checks passed. Spotlight and Launch Services queries returned only the installed app; the visual Spotlight list was not separately verified. These checks do not cover a clean Mac, different GPUs / DPI or long energy acceptance. See [localization](localization.md) for 0.1.10-specific validation.

## 0.1.10 Windows localization checks

[CI 47408170188](https://github.com/osmanozbk/MacBridge/actions/runs/47408170188), `56d29b9`, passed with English/Turkish resources, Turkish satellite deployment and the bilingual installer. Native/WPF, protocol/pairing, layout and temporary install/reinstall/uninstall checks succeeded. Physical Turkish UI, GPU streaming and SmartScreen acceptance were not separately tested.

## First public preview — December 5, 2026

The user approved making the existing repository and its history public. v0.1.10 packages reuse the verified Mac app and the Windows installer artifact from CI 47408170188; subsequent source changes affected documentation, packaging checks and the legacy development helper, not either application binary.

Windows Setup (60,114,848 bytes) and portable ZIP (62,988,853 bytes) matched the CI SHA-256/size manifest. Portable integrity, embedded runtime, native DLLs, Turkish resources and required licenses passed inspection. No Windows installation was performed from the Mac.

The verified Mac app was installed at `~/Applications/MacBridge.app`, replacing 0.1.9. The installed version and deep/strict signature passed; Keychain and privacy settings were not changed. This is a local update check, not a clean downloaded-device installation test.
