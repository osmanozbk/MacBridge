# Mac installation history — 0.1.8, November 11, 2026

Historical evidence, not current instructions. See [Mac installation](macos-installation.md) and [release packaging](installation-release.md). Work was completed without Windows access; receiver / protocol unchanged.

## Personal installation and packaging at that date

Installed location: `~/Applications/MacBridge.app`, opened through Finder. Closing the window leaves menu-bar operation; Quit exits fully.

```sh
sh scripts/build-macos.sh
# Quit MacBridge before replacing it.
python3 scripts/install-macos.py
python3 scripts/package-macos.py
```

No administrator required for user-folder installation. The installer checks bundle identity / signature and refuses running / foreign / debug-profile targets. It stages / verifies a copy, rolls back replacement errors and removes temporary files. Preferences / Keychain / trust / macOS security settings are not changed. Permission persistence is not guaranteed everywhere; this Mac showed ready.

Historical outputs under build/distribution: MacBridge-0.1.8-macOS-arm64.dmg, matching ZIP and size / SHA-256 JSON. DMG included the app, Applications shortcut and then-Turkish installation note. System Applications can require permission; ~ / Applications is the personal ZIP alternative. Packaging did not notarize, start services / upload or bypass security; no Intel / universal output.

macOS 27's `diskutil image create from` was used when available, with hdiutil fallback after capability detection. Local help / actual UDZO were verified; packaging on a physical macOS 14 host was not tested.

## UI and behavior

Optional Getting Started card stayed dismissed after relaunch; Setup and help reopened it. Permission was requested only through a user action; ready state offered Add display. Help covered Mac permissions, Windows, first code approval / reconnect / menu behavior and actual bundle version0.1.8(8).

Preparing showed native progress / Cancel. Explicit cancellation originally surfaced a closed-connection ProbeFailure; DisplaySession was fixed to suppress only canceled-operation failures, preserving real timeout / errors. Saved 30 / 60 preference defaulted to 60 if invalid. That historical selector was later removed from normal UI. System / Light / Dark affected only MacBridge presentations; QA restored System / 60. AppStorage held UI preferences, not identities / pins. An original geometric ICNS / icon-generation script was included, without runtime generation or external / SF Symbol app icon.

Idle gained no timer / discovery / capture / encoder; discovery started only when Add display opened.

## Verification

Release, 36 registered default Swift tests (hardware / display opt-in skipped), eight local real-media / failure scenarios (`build/video-check-jhy7cbga`) and two signed temporary-install tests passed. No Windows GPU / UI acceptance.

`MACBRIDGE_INSTALL_TEST=1 python3 tests/test_macos_install.py` checked clean / repeated install and preserving foreign bundles in temporary folders, without launching apps. Installed UI showed first-use dismissal / help / version and FPS persistence after relaunch. Light / dark home / help screenshots had no overlapping primary text / actions; help scrolled. Complete VoiceOver / text-size coverage remained open.

Recording permission was already ready; no withdrawal / regrant test was performed. New-device Local Network prompts and Windows pairing/discovery were not accepted in this stage.

A temporary localhost listener without TLS response exercised preparing / timeout / cancel. The first UI run timed out at 10 s without creating a display. After the cancellation-message fix, explicit GUI Cancel returned ready without error / display creation; listener closed, test host cleared and diagnostics collapsed. TLS validation stayed strict and no trust was saved.

ZIP extraction / read-only DMG mounting checked plist, ICNS, executable hashes, nested signatures and manifest; DMG detached afterward. Final cancellation-fix app / ZIP / DMG matched the same Release. ZIP 1.71 MiB / DMG 1.73 MiB; SHA-256 values were in adjacent JSON.

This was a personal development preview signed Apple Development, with no Developer ID identity available then. Developer ID, hardened runtime, timestamp, notarization / stapling and a clean Mac Gatekeeper check remained open at that date. No password was collected, binary uploaded to Apple / GitHub Release or Gatekeeper disabled. Later signing results do not rewrite this history.

Sources read November 11 UTC: [onboarding HIG](https://developer.apple.com/design/human-interface-guidelines/onboarding), [AppStorage](https://developer.apple.com/documentation/swiftui/appstorage), [preferredColorScheme](https://developer.apple.com/documentation/swiftui/view/preferredcolorscheme(_:)) (both macOS 11+, target 14 unchanged), [notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). Xcode 27.2 / Swift 6.4.2 retained.

Final installed idle sample: 10.011 s, CPU 0.1% one-core, RSS 103.17→103.19 / peak 103.19 MiB, ignored `build/ui018-idle-process.json`. Not battery / footprint / system power or a matched version comparison. Left ready in System appearance / cap 60, capture off.
