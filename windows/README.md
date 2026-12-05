# Windows receiver

Displays the second desktop of apps running on the Mac. WPF manages the window; native Media Foundation/Direct3D 11 handles video. The initial target is Windows 11 x64. ARM64 and other Windows releases have not been verified.

## Packaged installation

Setup EXE and portable ZIP include the .NET runtime and native DLLs. Running them does not require Visual Studio, CMake or the .NET SDK. Packages are currently unsigned, so Windows may show a security warning. Download [v0.1.10](https://github.com/osmanozbk/MacBridge/releases/tag/v0.1.10).

- **Setup:** installs per user, with a Start menu shortcut and uninstall registration. No administrator access is required.
- **Portable ZIP:** extract the entire archive and open `MacBridge.Receiver.exe`; do not move the EXE out on its own.
- **Update:** close MacBridge and install the new Setup to the same folder. Pairing is retained.
- **Uninstall:** use Windows Settings → Apps. Pairing and identity records are not deleted automatically.

[Packaging and verification limits](../docs/installation-release.md).

## Connect

1. Connect both computers to the same LAN.
2. On first use, choose **Pair with Mac…**. On the Mac, use **Add display…**, compare the short code and approve it on both screens.
3. After pairing, choose **Ready to connect** and start the connection from the Mac.
4. **F11** enters full screen; **Esc** returns to the window. **Stop** closes the listener and active connection.

Normal use requires no copied IP address or certificate fingerprint. After changing networks, use **Stop → Refresh network → Ready to connect**. **Forget Mac…** removes trust in the saved peer. Pairing a new computer replaces the old record.

No port is opened before the listener is started. Video uses TCP 54433, initial pairing uses TCP 54434, and local discovery uses DNS-SD. Firewall rules are not added automatically. If Windows asks, allow access only on the local network you intend to use. No internet port forwarding is needed.

## Language

English is the default, including on a Turkish Windows installation. Choose **Türkçe** in the window header and restart MacBridge to use Turkish. The preference is stored per user; changing it does not interrupt a running stream. [Resource design and checks](../docs/localization.md).

## Develop from source

Required tools:

- .NET 10 **x64 SDK**.
- Visual Studio or Build Tools with **Desktop development with C++**, x64 MSVC, Windows SDK and **C++ CMake tools for Windows**.
- Git.

```powershell
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release
```

To update, close the app, run `git pull --ff-only` in the repository, and run the same command. The first native build downloads dependencies and takes longer. The script finds an appropriate installed toolchain instead of assuming a fixed Visual Studio path, and resets incompatible CMake caches.

`MSB3073` is a general child-command failure. To see the underlying output:

```powershell
powershell -NoProfile -File .\windows\build-native.ps1
```

Add missing C++/SDK workloads through Visual Studio Installer. If .NET 10 is not listed, check the x64 SDK installation with `dotnet --list-sdks`. [Microsoft .NET installation on Windows](https://learn.microsoft.com/en-us/dotnet/core/install/windows).

## Build packages and run checks

NSIS 3.11+ is needed only to build Setup:

```powershell
powershell -NoProfile -File .\windows\package.ps1
```

`build/distribution` contains Setup, portable ZIP and a SHA-256/size manifest. Packages are self-contained; WPF trimming and Native AOT are not used. Embedded .NET/WPF notices are copied to `licenses/dotnet`; packaging fails if required notices or the Turkish satellite assembly are missing.

[Windows build](https://github.com/osmanozbk/MacBridge/actions/workflows/windows.yml) checks native/WPF builds, protocol/pairing behavior and installation–reinstallation–uninstallation in a temporary folder. Artifacts are kept for seven days. CI does not replace real-device GPU, text-quality or DPI checks.

## Developer tools

Manual IP/certificate fields, the TLS test and frame/timing counters are hidden in normal use. To enable them only for one launch from PowerShell:

```powershell
cmd /c 'set "MACBRIDGE_DEVELOPER_TOOLS=1" && dotnet run --project .\windows\MacBridge.Receiver.csproj -c Release'
```

This flag is not an authorization boundary; mutual TLS and saved device validation remain required. The video listener has no total duration or connection-count quota. Only developer TLS diagnostics have a 15-minute/16-attempt limit.

[Previous version records](../docs/windows-history.md), [video protocol](../docs/video-stream.md), [security](../docs/security.md).
