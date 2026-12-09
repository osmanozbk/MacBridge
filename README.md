# MacBridge

Use a Windows computer as a second display for your Mac. MacBridge creates an extended desktop on the Mac and streams it to a Windows receiver on the same local network. Apps, keyboard and trackpad stay on the Mac.

Low battery, CPU and memory overhead on the Mac is the main priority. Video is not recorded to disk. There is no cloud account, telemetry or relay server.

## How it works

- The Mac creates a 1920 × 1080 virtual display. ScreenCaptureKit captures it and VideoToolbox encodes H.264 in hardware.
- The Windows receiver presents video through Media Foundation and Direct3D 11. **F11** enters full screen; **Esc** returns to the window.
- Devices are discovered locally. Compare and approve a short code on both screens once; subsequent connections need no copied IP address or fingerprint.
- Video uses mutual TLS with saved device identities. Disconnection, locking or sleeping the Mac stops the session. Streaming never resumes automatically.

## Status and requirements

**MacBridge is a personal-use preview.** Real streaming has been tested over Wi-Fi and Ethernet. A 30-minute Wi-Fi laptop run completed with 85,514 received and displayed frames, averaging 47.5 FPS. Actual cadence depends on content, network and hardware. [Measurement record](docs/wifi-long-validation-20261203.md).

| Platform | Requirements and limits |
| --- | --- |
| Mac sender | Packages target Apple Silicon. The build target is macOS 14+, but virtual displays use private `CGVirtualDisplay` APIs. Compatibility across macOS releases has not been verified. |
| Windows receiver | x64; physical device tests used Windows 11. Media Foundation, Direct3D 11 and a compatible graphics driver are required. |
| Network | Both devices on the same LAN, over Wi-Fi or Ethernet. Internet connections are not supported. |

The 0.1.10 Mac DMG/ZIP is Developer ID signed and notarized by Apple. Windows 0.1.11 Setup/ZIP includes the .NET runtime, native DLLs and application icons, and is currently unsigned. [Mac 0.1.10](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.10), [Windows 0.1.11](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.11). [Packaging and verification](docs/installation-release.md).

Audio, remote keyboard/mouse, multiple receivers, HDR/4K and browser receivers are outside the current scope. Different GPU/DPI configurations, physical sleep/permission withdrawal and controlled long battery comparisons remain open. [Known limits and remaining work](docs/work-plan.md).

## Install

Download the [Mac preview](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.10) or [Windows preview](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.11). No Git, SDK or compiler is needed to run the packages.

- **Apple Silicon Mac:** open the [DMG](https://github.com/osmanozbk/MacBridge/releases/download/v0.1.10/MacBridge-0.1.10-macOS-arm64.dmg) and drag MacBridge to Applications. A ZIP is also available.
- **Windows x64:** run [Setup](https://github.com/osmanozbk/MacBridge/releases/download/v0.1.11/MacBridge-0.1.11-win-x64-Setup.exe), or extract the complete portable ZIP. The runtime is included. Windows packages are unsigned; Windows may show a security warning.
- Quit the running app before updating. Install at the same location to keep a single app copy. Pairing is stored separately.

This is a preview; the private Mac virtual-display API and hardware/network differences limit compatibility. Release assets include SHA-256/size manifests.

## Connect

1. On first use, choose **Pair with Mac…** in the Windows receiver.
2. Open MacBridge on the Mac. Use **Allow screen recording…** if needed, and grant local network access if macOS asks.
3. Choose **Add display…** and select the Windows computer. Compare the code and approve it on both devices.
4. For later sessions, choose **Ready to connect** on Windows, then **Add display…** on the Mac.
5. Move your Mac windows to the second desktop. Choose **Disconnect** when finished; the virtual display is removed too.

Closing the Mac window leaves the app in the menu bar. Reopen it there or choose **Quit**. One Windows identity is saved at a time. [Usage and troubleshooting](docs/personal-use.md).

### Language

Both apps start in **English** by default and offer **Türkçe**. Change Language in the Mac setup/help sheet or the Windows window. Restart MacBridge to apply the saved choice; changing it does not interrupt an active stream.

## Build from source

### Mac

Requires Xcode, Swift tools 6.2+ and CMake 3.25+. The first build downloads pinned pairing component sources.

```sh
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
sh scripts/build-macos.sh
open build/macos.noindex/MacBridge.app
```

Without a local Apple Development identity, the script uses ad-hoc signing. This is not a distribution signature. On first pairing, the app creates its device identity in Keychain; end users do not install .NET or certificate files. [Mac development](docs/development.md), [installation](docs/macos-installation.md).

### Windows

Requires the .NET 10 **x64 SDK**, and Visual Studio or Build Tools with **Desktop development with C++**, Windows SDK and CMake tools. These are not needed to run a packaged build.

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

Native DLLs are built on the first run. [Windows setup and development](windows/README.md).

## Development

```sh
swift test --package-path macOS --configuration release
python3 -m unittest discover -s tests -p 'test_*.py'
```

Hardware, display and interoperability tests require explicit opt-in. Developer tools are hidden in normal use and enabled with `MACBRIDGE_DEVELOPER_TOOLS=1`. Normal streaming has no total duration quota; timed experiments are separate developer modes.

Sources live in `macOS/`, `windows/` and `pairing/`, which is used only for initial identity setup and pairing. [Architecture](docs/architecture.md), [performance methodology](docs/performance.md), [documentation index](docs/README.md).

## Contributing and license

See [CONTRIBUTING.md](CONTRIBUTING.md) for contributions and [SECURITY.md](SECURITY.md) for vulnerability reports.

The main project uses the [MIT license](LICENSE). UKEY2, BoringSSL, Protobuf and Abseil retain their own licenses, included in app packages. Windows packages also carry the embedded .NET/WPF and apphost notices under `licenses/dotnet`. [Component versions, sources and licenses](pairing/README.md).
