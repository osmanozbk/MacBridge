# Development

## Build

The Mac requires Xcode, Swift tools 6.2+ and CMake 3.25+. Open `macOS/Package.swift` in Xcode or build from the repository root:

```sh
sh scripts/build-macos.sh
open build/macos.noindex/MacBridge.app
```

The script builds pinned pairing sources and assembles a Release app. It uses an Apple Development identity when available, otherwise ad-hoc signing. Distribution uses an explicit Developer ID identity; see the [release process](installation-release.md). Avoid switching signing identities for the installed app: macOS permissions and existing Keychain ACLs can depend on them.

Use `MACBRIDGE_APP_PATH` to select another `.noindex` build location. Quit the running app before installing with `python3 scripts/install-macos.py --source PATH`. The installer verifies the bundle and signature and does not modify privacy permissions or pairing.

Windows requires the .NET 10 x64 SDK, MSVC, Windows SDK and CMake tools. [Windows build and troubleshooting](../windows/README.md). A Mac cross-build does not verify WPF, Schannel or the native decoder.

## Checks

```sh
swift test --package-path macOS --configuration release
python3 -m unittest discover -s tests -p 'test_*.py'
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-protocol
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-listener
```

Windows CI also builds the native DLL and WPF app, checks pairing and layout, and exercises installer/reinstaller/uninstaller behavior. It does not replace real-device GPU, DPI, text-quality or energy checks.

Hardware checks are opt-in:

```sh
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release
MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release
```

Display tests create, move and remove real virtual displays. Close MacBridge and avoid other display changes during them. Media tests use synthetic NV12 buffers and the real hardware encoder. Run performance comparisons separately; concurrent tests distort measurements. Pairing interoperability uses `MACBRIDGE_PAIRING_TEST=1`; the identity-generation check uses `MACBRIDGE_PAIRING_LIBRARY` pointing to the built dylib. These tests use temporary identities rather than replacing saved trust.

## Diagnostics

Normal UI hides developer controls. `MACBRIDGE_DEVELOPER_TOOLS=1` enables them for an explicit development launch. It is not an authorization boundary: certificate validation and pairing still apply. Timed experiments and profiling helpers are not started during normal use.

`scripts/check-video-stream.py --app PATH` runs the signed app against a temporary localhost mTLS/parser endpoint. Use `--mode resize-ack` or `--mode stall-after-first` for focused delay/timeout checks. This exercises the Mac encoder and transport, not Windows decoding. The app needs its normal screen permission and an existing identity, and no other instance should be running.

For real capture diagnostics, launch the app through Launch Services so macOS uses its own permission identity:

```sh
open -W -n -a "$PWD/build/macos.noindex/MacBridge.app" --stdout "$PWD/build/capture.jsonl" --stderr "$PWD/build/capture.stderr" --args --validate-capture --fps=60
```

The explicit mode creates its own virtual display and fixture, reports JSON, cleans up and exits. `--duration=1…1800` changes the test length. A synthetic interruption notification is not a real sleep test. Scripts for process sampling, power summaries and an isolated profiling copy remain under `scripts/`; follow the [measurement method](performance.md).

## Localization and code changes

Docs and code names are English. Apps default to English and provide Turkish after relaunch. Add Mac strings to both `macOS/Resources/{en,tr}.lproj` tables, and Windows strings to `Strings.resx` / `Strings.tr.resx`. Use `L10n` helpers so interpolated values remain separate from format templates. Protocol identifiers and certificate subjects are stable technical values.

Video processing runs off the main thread, and frames stay out of UI state. For changes to parsing, authorization, cancellation or resource cleanup, include regression tests and summarize the results in the pull request. See the [contribution guide](../CONTRIBUTING.md) for platform checks and performance comparisons.

Keep build products and raw traces under the ignored `build/` directory. Keep private keys and personal screenshots out of the repository.
