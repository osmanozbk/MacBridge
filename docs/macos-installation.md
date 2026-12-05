# Mac installation

## Packaged app

The 0.1.10 Apple Silicon DMG/ZIP is Developer ID signed and notarized by Apple. Download it from the [v0.1.10 release](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.10). Gatekeeper accepted the app on the development Mac; first downloaded installation/permission flow on another clean physical Mac remains separate.

- **DMG:** open it and drag MacBridge to Applications.
- **ZIP:** extract the entire archive and move `MacBridge.app` to Applications. `~/Applications` is an option for a per-user installation without administrator access.
- **Update:** choose **Quit** in the running app before replacing it at the same location.

Identities and pairing remain in Keychain. Signing or installation-path changes may require macOS permission again; permission continuity is not guaranteed across all devices. Disabling Gatekeeper or screen recording protections is not an installation step.

## First launch

MacBridge stays in the menu bar when its control window is closed. Use **Allow screen recording…** to grant macOS permission, and allow local network access if requested. Reopen the app if the system asks.

Choose **Pair with Mac…** on Windows and **Add display…** on the Mac. Compare the code and approve it on both screens. Device identities are created inside the app. End users do not install .NET or transfer CSR / certificate files. The developer's distribution certificate is separate from device pairing.

Both apps default to English. The Mac help sheet offers **Türkçe**, applied after restarting MacBridge. [Language support](localization.md).

## Per-user installation from source

With Xcode, Swift tools 6.2+ and CMake 3.25+, run from the repository root:

```sh
sh scripts/build-macos.sh
# Quit the installed MacBridge first, if it is running.
python3 scripts/install-macos.py
```

The normal build copy is `build/macos.noindex/MacBridge.app`; the installed copy is `~/Applications/MacBridge.app`. The installer verifies source / destination bundle identity and signature. It refuses a running app or another application's destination. It validates a temporary copy before replacing the target and restores the previous bundle on failure. It does not edit Keychain or privacy databases.

`.noindex` keeps development app copies out of Spotlight. The installer removes only its own validated legacy `build/MacBridge.app` and points Launch Services at the installed copy; it does not reset the search index.

If macOS prevents replacing an already signed build artifact, use a fresh output location rather than weakening system protections:

```sh
export MACBRIDGE_APP_PATH="$PWD/build/macos.noindex/localization-0.1.10/MacBridge.app"
sh scripts/build-macos.sh
python3 scripts/install-macos.py --source "$MACBRIDGE_APP_PATH"
```

The same environment variable selects the source for packaging and notarization. It does not change the installed destination automatically.

## Packaging

```sh
python3 scripts/package-macos.py
```

Creates a DMG / ZIP and SHA-256 / size manifest from the selected signed build. This command does not sign, upload or notarize it. Outputs are in `build/distribution`. See the [package record](installation-release.md) for Developer ID / notary setup and actual validation results.

[Connection help](personal-use.md), [development and tests](development.md), [0.1.8 installation history](macos-installation-history.md).
