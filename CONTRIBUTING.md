# Contributing

MacBridge extends a Mac desktop onto a Windows display. Start with the [README](README.md), then read the [architecture](docs/architecture.md), [security](docs/security.md) or [performance](docs/performance.md) guide relevant to your change.

## Before submitting a change

Search [existing issues](https://github.com/osmanozbk/MacBridge/issues) for the same problem. Use the [private reporting process](SECURITY.md) for security concerns. Discuss new runtime dependencies, protocols, cloud services or major architecture changes in an issue first.

Create a branch from `main` in your fork. Keep each pull request focused on one change. Include steps to reproduce the original problem, explain the new behavior and list the checks you ran on each platform. For performance changes, include a comparison using the [same workload and settings](docs/performance.md#measurement-method).

## Development principles

- The Mac sends; Windows receives video. Input stays on the Mac.
- Battery, CPU and memory cost on the Mac take priority. Do not grow queues to increase FPS; compare performance with the same workload.
- Keep frames out of UI state. Avoid unbounded queues, a Task per frame and encoding on the main thread.
- Preserve certificate pins, mutual TLS and confirmation on both devices. Never share real device keys or screen content.
- Use English for code and documentation. Keep user-facing strings in the English/Turkish localization resources. Comments should explain intent, contracts or concurrency rules rather than repeat the code.
- Preserve error handling and cleanup around private virtual display APIs. A build deployment target is not a compatibility guarantee for every macOS release.

## Checks

From the repository root with the required platform tools installed:

```sh
swift test --package-path macOS --configuration release
python3 -m unittest discover -s tests -p 'test_*.py'
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-protocol
dotnet run --project tests/ReceiverProbeChecks -c Release -- --video-listener
```

The last command uses temporary identities and localhost TLS connections. It does not write user pairing records. macOS may require access to cryptographic system services. Tests that change real displays or use hardware are opt-in; see the [development guide](docs/development.md).

Build the Mac app with `sh scripts/build-macos.sh`. For Windows changes, run the Windows build job and relevant checks. Mac cross-compilation does not verify WPF, GPU or Schannel behavior. State which checks were skipped or could not run. Add regression tests for parsing, authorization or lifetime changes; avoid tests that simply repeat UI implementation details.

Contributions are offered under the project's [MIT license](LICENSE). Retain upstream component licenses and notices. Follow [SECURITY.md](SECURITY.md) when reporting vulnerabilities.
