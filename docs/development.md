# Development and verification

## Environment

Local command output recorded on November 6, 2026: Xcode 27.2 (27B52), Swift 6.4.2, arm64 macOS 27.2 and .NET SDK 10.0.301. These are observed local versions; the stable / beta release channel was not independently verified for each. The project does not intentionally require beta-only features.

The Mac package uses Swift tools 6.2 and a macOS 14+ build target. Observation raised the original skeleton's 13.0 minimum. Private virtual-display APIs prevent a blanket compatibility claim across macOS releases. The Windows WPF project uses .NET 10; physical device details are recorded with individual experiments.

## Mac

From the repository root:

```sh
swift build --package-path macOS --configuration release
sh scripts/build-macos.sh
open build/macos.noindex/MacBridge.app
```

Xcode can also open `macOS/Package.swift`. The script assembles a Release executable into an app bundle. It uses a local Apple Development identity when available, otherwise warns and signs ad hoc. Normal **Add display** manages a connection; the menu bar provides status, stop and quit. The screen is arranged to the right of the main display. Exit stops the session. Manual virtual-display and timed 30 / 60 FPS experiments are visible only with `MACBRIDGE_DEVELOPER_TOOLS=1`. Discovery and short-code pairing run while Add display is open, not continuously while idle.

Info.plist defines identity / version, icon, menu-app behavior, local network usage text and the `_macbridge._tcp` Bonjour service. The bundle identifier stays `local.macbridge.sender`. The same local Apple Development identity preserved screen permission across the earlier local rebuilds. Request capture permission through the app. Changing signing identity or using ad-hoc fallback can require permission again. `MACBRIDGE_SIGNING_IDENTITY` accepts an identity name or SHA-1; private keys stay in Keychain. The 0.1.9 distribution was Developer ID signed / notarized, which is separate from the default development signature. [Distribution commands](installation-release.md).

0.1.10 adds `en.lproj` and `tr.lproj` resources. The build script copies them into the app, and the package guard requires both languages. Use the setup / help language picker, then relaunch. [Localization design and checks](localization.md).

If a previously signed build cannot be replaced by the current process, set `MACBRIDGE_APP_PATH` to a fresh `.noindex` app path for build, package and notary commands. Do not disable OS protections. Install that build with `scripts/install-macos.py --source PATH`.

## Windows receiver

`windows/MacBridge.Receiver.csproj` contains the .NET 10 / WPF receiver. Persistent identities / mTLS, short-code first pairing, DNS-SD, native Media Foundation / Direct3D 11 video and full screen are implemented. Initial real video and a 180-second run were verified; long GPU / text-quality / energy acceptance remains open. See the [Windows guide](../windows/README.md). Mac win-x64 Release cross-build/publish passed, but real WPF, TLS and hardware decoder execution must be tested on Windows. The Mac cannot run the Windows app.

Initial Mac-only checks can cover creating / removing a virtual screen, moving a window, capture, hardware encoder selection and local resource cost. They do not verify end-to-end latency, receiver text quality or complete two-device behavior.

## Working style

Make small, focused changes and build the affected platform. Avoid unnecessary UI architecture. Split concrete responsibilities into files when needed, rather than adding speculative generic interfaces, service containers or common modules.

Test partial packets, oversized inputs, rejected identities, timeout, interruptions, repeated stop and cleanup. Swift Testing lifecycle checks are opt-in because they change real displays, and run serially within the group.

```sh
MACBRIDGE_DISPLAY_TEST=1 swift test --package-path macOS --configuration release
```

This creates / removes a screen 20 times and can briefly rearrange the desktop. Default tests skip it; a skip is not successful hardware verification. Keep the app's virtual display closed and do not attach / detach other displays during the run.

## Verification limits

Building a skeleton does not prove a virtual display or stream works. Performance testing needs a real pipeline. Initial records are in [sources.md](sources.md). State when UI, VoiceOver or light / dark inspection could not run.

`.build` and `build` outputs are ignored and must not be included in source archives. Do not commit pairing keys, screenshots or Instruments traces. Share anonymized measurement summaries where appropriate.

## Media tests and measurements

```sh
MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release
```

Synthetic NV12 inputs exercise the real hardware encoder without screen permission or reading display contents. Default checks cover counters, invalid display selection and cancellation. Hardware / display tests are opt-in; both flags can be combined for functional checks, but do not run screen-cycle and encoder tests together for performance measurements because their loads interfere.

For real capture, enable developer tools in `build/macos.noindex/MacBridge.app`, grant permission and reopen only MacBridge if requested. Create the virtual screen, run the 30 FPS experiment and inspect its result after 30 seconds. Repeat with 60 FPS under the same conditions. Results are not persisted after exit; pixels are never saved to disk.

`scripts/measure-process.py` is a development tool, not a runtime dependency. It uses Python 3 and macOS ps, sampling target CPU time and RSS without reading command contents or pixels. Follow the [performance methodology](performance.md).

## Automated capture through the real app

Use Launch Services rather than xctest so capture uses the app's own TCC identity. Screen permission must already be granted, and no other MacBridge instance should be open. From the repository root:

```sh
open -W -n -a "$PWD/build/macos.noindex/MacBridge.app" --stdout "$PWD/build/capture-30.jsonl" --stderr "$PWD/build/capture-30.stderr" --args --validate-capture --fps=30
```

For 60 FPS, change the filenames and use `--fps=60`. stdout may append; read the final JSON line for each run or use new filenames. The mode creates its own virtual display and moving test window, runs the normal pipeline for 30 seconds by default, cleans up, reports JSON and exits. It does not move physical displays or user windows and is disabled in normal operation.

`type=progress` is intermediate; use `type=result` for the outcome. `passed=true` means no error, at least one encoded frame, the requested duration completed (or the selected interruption occurred), and the initial display set returned. `fixtureRecoveredToVisibleScreen` is reported separately and proves nothing about arbitrary apps' windows. This is not certification of constant 30 / 60 FPS, text clarity, battery life or absence of leaks. Only numeric / error data is reported, not image files.

### Long runs and interruptions

Normal local UI experiments remain 30 seconds. Developer validation accepts `--duration=1…1800`. Invalid, duplicate numeric or unknown options fail before starting; a mistyped duration does not silently fall back to 30 seconds.

```sh
open -W -n -a "$PWD/build/macos.noindex/MacBridge.app" --stdout "$PWD/build/long-30.jsonl" --stderr "$PWD/build/long-30.stderr" --args --validate-capture --fps=30 --duration=1800
```

`--interrupt-after=5` sends `NSWorkspace.willSleepNotification` within the app process. It tests the handler and cleanup, not real sleep / lock. Combined with `--change-display-mode`, it instead changes only the app's virtual screen to 1280 × 720 through public CoreGraphics; the session should detect that and stop. Physical displays are unchanged. The interruption must be earlier than the duration.

The process sampler's `--progress-every=60` prints minute summaries, writing full samples to `--output` only when finished. App exit can yield `status=process_unavailable`; interpret it alongside the app result. PID reuse is checked. The sampler attaches no debugger and reads no frames.

If a 30-minute development run must prevent idle sleep, use a separate `caffeinate -i -w APP_PID -t 1860`. It ends with the process or timeout and is not production app behavior. It does not block screen locking / display sleep or write permanent power settings. Real sleep / lock tests require a separate user session.

### User-triggered real lock check

`--validate-capture --fps=30 --duration=120 --expect-system-pause` does not lock / sleep the Mac. After the initial progress line, the user locks it. Cleanup triggered by a system event ends the report early successfully; no event within the duration fails. This option cannot be combined with simulated interruption / mode changes. The user authenticates only through macOS. [Lifecycle results and API limits](session-lifecycle.md).

## Two-platform workflow

Both apps share this repository. Close the receiver before updating it with `git pull --ff-only`, then rebuild it on Windows. Normal connections use local discovery and short-code approval once; manual IP / fingerprint entry is diagnostics only. Saved identity is retained and the current address comes from discovery. Disconnection never automatically restarts a stream. Local cross-build/loopback checks are not real Windows UI or Schannel acceptance.
