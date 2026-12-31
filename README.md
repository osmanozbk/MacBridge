# MacBridge

[![Windows build](https://github.com/osmanozbk/MacBridge/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/osmanozbk/MacBridge/actions/workflows/windows.yml)

Use a Windows computer as a wireless second display for your Mac. MacBridge extends the Mac desktop and streams it over your local network. Keyboard and trackpad input stay on the Mac.

The Mac uses ScreenCaptureKit and hardware H.264 encoding; Windows uses Media Foundation and Direct3D 11. Devices pair by comparing a short code, then connect with pinned mutual TLS. No account, cloud relay, telemetry or video recording is involved.

## Install

Download the installers from [Releases](https://github.com/osmanozbk/MacBridge/releases).

- **Mac:** open the DMG and drag MacBridge to Applications, or extract the ZIP into `~/Applications`.
- **Windows:** run Setup, or extract the entire portable ZIP and open `MacBridge.Receiver.exe`. The .NET runtime is included.
- Quit the app before updating and replace it at the same location. Pairing is retained.

Mac release packages are Developer ID signed and notarized by Apple. Windows packages are currently unsigned and may trigger a security warning. Each release includes SHA-256 manifests.

## Connect

1. Connect both computers to the same local network.
2. On Windows, choose **Pair with Mac…**. On the Mac, choose **Add display…**.
3. Select the computer, compare the code and approve it on both screens.
4. For later sessions, choose **Ready to connect** on Windows, then select it from **Add display…** on the Mac.
5. Move your windows to the new desktop. Use **F11** for full screen on Windows and **Esc** to return.

Arrange the display in macOS Display Settings; MacBridge remembers its last position. **Disconnect** removes the virtual display. Lock, sleep or a lost connection stops streaming; it never resumes automatically. Closing the Mac window leaves the menu-bar app running.

Both apps default to English and offer **Türkçe**. Change Language in the Mac help sheet or Windows window, then restart the app.

## Requirements and limitations

MacBridge is preview software.

| Platform | Requirements |
| --- | --- |
| Mac | Apple Silicon packages; macOS 14+ build target. Private `CGVirtualDisplay` APIs mean compatibility with every macOS release is not guaranteed. |
| Windows | x64; tested on Windows 11. Requires compatible Media Foundation / Direct3D 11 graphics drivers. |
| Network | Same LAN, over Wi-Fi or Ethernet. No internet port forwarding. |

The current profile is 1920 × 1080 SDR. Actual frame rate depends on content, network and hardware; low Mac resource use takes priority over forcing a constant cadence. [Performance and measurement limits](docs/performance.md).

Audio, remote input, multiple receivers, HDR/4K, ARM64 Windows and browser receivers are not supported. Physical sleep/permission changes, different GPU/DPI combinations and controlled battery comparisons still need broader testing.

## Build from source

**Mac:** Xcode, Swift tools 6.2+ and CMake 3.25+.

```sh
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
sh scripts/build-macos.sh
open build/macos.noindex/MacBridge.app
```

**Windows:** .NET 10 x64 SDK, Visual Studio or Build Tools with **Desktop development with C++**, Windows SDK and CMake tools.

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

The first build downloads pinned pairing dependencies. These development tools are not required for packaged installations.

## Documentation and contributing

[Usage and troubleshooting](docs/personal-use.md) · [Windows guide](windows/README.md) · [Development](docs/development.md) · [Architecture](docs/architecture.md) · [Security](docs/security.md) · [Release process](docs/installation-release.md)

For connection problems, start with [troubleshooting](docs/personal-use.md#troubleshooting). If the problem persists, [open an issue](https://github.com/osmanozbk/MacBridge/issues/new/choose) with the app versions and steps to reproduce it. Keep keys, pairing codes and screen content private.

See [CONTRIBUTING.md](CONTRIBUTING.md) for changes and [SECURITY.md](SECURITY.md) for private vulnerability reports.

MacBridge is [MIT licensed](LICENSE). The initial-pairing component retains its upstream licenses; [sources and notices](pairing/README.md) are included in packages.
