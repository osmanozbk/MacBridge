# Release process

Publish preview releases with a version tag such as `v0.1.12`. Keep tags for published releases immutable. Temporary experiment checkpoints are not releases. Describe user-visible changes and verification in the GitHub release notes; do not maintain duplicate development diaries.

## Version and artifacts

Set the Mac version/build in `macOS/Resources/Info.plist` and the Windows version in `windows/MacBridge.Receiver.csproj`. Build artifacts stay under ignored `build/` and are uploaded to the release, not committed.

Each release includes:

- Apple Silicon Mac DMG, ZIP and SHA-256/size manifest.
- Windows x64 self-contained Setup, portable ZIP and SHA-256/size manifest.
- The MIT license and upstream notices, including the bundled .NET/WPF licenses.

Do not overwrite an existing version's assets with a different binary. Use a new version for fixes. Keep older release tags and downloads available.

## Mac signing and notarization

Use a Developer ID Application identity already installed in Keychain:

```sh
export MACBRIDGE_SIGNING_IDENTITY='Developer ID Application: NAME (TEAM_ID)'
export MACBRIDGE_APP_PATH="$PWD/build/macos.noindex/release/MacBridge.app"
sh scripts/build-macos.sh
```

Developer ID builds use hardened runtime and an Apple timestamp. Private keys stay in Keychain. Configure the notary profile in your own Terminal:

```sh
xcrun notarytool store-credentials MacBridge-Notary --apple-id APPLE_ACCOUNT_EMAIL --team-id TEAM_ID
```

The command prompts for an app-specific password. Do not put credentials in source, command arguments or chat. Then run:

```sh
sh scripts/notarize-macos.sh MacBridge-Notary
```

The script submits the app, staples and validates its ticket, packages it, signs the DMG with the app's Developer ID, submits it, staples that ticket and updates the manifest. `MACBRIDGE_APP_PATH` must remain set to the same source. A changed app needs new notarization. [Apple's notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow).

Before upload, verify strict/deep signatures, app and DMG tickets, Gatekeeper assessment, ZIP contents and manifest hashes. Try installation/reinstallation with `scripts/install-macos.py` against a temporary destination. A development-machine check does not prove first launch on a clean downloaded Mac.

To update the local installed app, quit it and run `python3 scripts/install-macos.py --source "$MACBRIDGE_APP_PATH"`. Keep the installation path and signing identity consistent. Do not reset privacy settings as a routine update step.

## Windows packaging

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

Requires the Windows build tools and NSIS 3.11+. The script publishes self-contained x64, includes native DLLs and localization resources, and rejects missing redistribution notices. WPF trimming and Native AOT are not used. The embedded runtime is updated by publishing a new package, not by updating the system .NET installation.

Setup installs per user under LocalAppData with a Start menu shortcut and uninstall registration. It needs no administrator access, service or automatic firewall rule. Uninstall preserves unknown files and identity/trust data. Updating is a reinstall to the same path, not an atomic rollback.

Run the Windows workflow and `windows/test-installation.ps1` before publication. Check native/WPF builds, protocol/pairing, layout, packaging, clean installation, reinstall and uninstall. Physical GPU behavior and SmartScreen acceptance require separate device checks. Windows packages are currently unsigned; do not describe them as signed or universally accepted by Windows.

## Publication

Create a draft release for the exact tested commit, upload verified artifacts, then publish it as a prerelease while the app remains a preview. Include compatibility limits, signing status and concise changes. Verify uploaded sizes/digests against local manifests. Do not upload credentials, raw logs or profiling builds.
