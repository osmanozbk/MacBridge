# Windows development history — November 6–December 3, 2026

These versions, commands and deadlines describe their historical stage. Use the [current guide](../windows/README.md). Manual fingerprint transfer / separate .NET runtime installation are no longer daily onboarding requirements.

## Initial receiver and source workflow

.NET 10 / C# / WPF, one window, F11 full-screen / Esc restore. First real target Windows 11 x64; other architectures / systems unverified. 0.1.3 added persistent identity / manual mutual trust / mTLS; 0.1.4 added H.264 / Media Foundation / D3D11. Build success does not measure GPU decoding / color / clarity / sustained behavior. No startup port / recording / telemetry / firewall rule or third-party NuGet package. User-started probes bind selected local IP / TCP 54433 for up to 15 minutes. WPF owns UI, native code owns video.

Historical source setup required .NET 10 x64 SDK (also Desktop Runtime), Git, then C++ workload / Windows SDK for 0.1.4 and CMake tools for 0.1.7. Reopen Terminal after installation and check dotnet --info. WinGet alternative: [official .NET install](https://learn.microsoft.com/en-us/dotnet/core/install/windows). Full Visual Studio IDE is optional if Build Tools supplies the required components.

```powershell
winget install --id Microsoft.DotNet.SDK.10 --exact
git clone https://github.com/osmanozbk/MacBridge.git
cd MacBridge
dotnet run --project windows/MacBridge.Receiver.csproj --configuration Release
```

For an existing checkout use git pull --ff-only, never force-reset unreviewed local edits. Authenticate through GitHub without placing tokens / passwords in source. Stop the old receiver before rebuilding / updating native DLLs.

Early Actions artifacts were framework-dependent: extract the entire ZIP, keep native DLLs beside EXE, install Microsoft.DotNet.DesktopRuntime. 10 x64 if needed. They were unsigned development outputs, not self-contained installers. Current packages embed the runtime. A Mac cross-build cannot supply a Windows-built native DLL.

Initial manual checklist: readable startup, F11 / button / Esc, restore from maximized, Alt+F4 / process exit, 100 / 150 / 200% DPI, compact / high-contrast and Tab / Enter. Record OS / architecture / GPU / monitor / scale; Mac compilation is not these checks. No superficial skeleton-test project was added.

```sh
dotnet build windows/MacBridge.Receiver.csproj -c Release -r win-x64 --self-contained false
dotnet publish windows/MacBridge.Receiver.csproj -c Release -r win-x64 --self-contained false -o build/windows-x64
```

EnableWindowsTargeting restores official targeting packs on Mac, not WPF execution. No custom PackageReference; Microsoft SDK / runtime packs can restore from NuGet. Generated bin / obj / build remain ignored.

Read November 6: [WPF](https://learn.microsoft.com/en-us/dotnet/desktop/wpf/overview/), [NETSDK1100](https://learn.microsoft.com/en-us/dotnet/core/tools/sdk-errors/netsdk1100), [Desktop SDK](https://learn.microsoft.com/en-us/dotnet/core/project-sdk/msbuild-props-desktop), [install guide](https://learn.microsoft.com/en-us/dotnet/core/install/windows). Local SDK 10.0.301 built / published win-x64 with zero warnings / errors and PE x64 apphost, without real Windows launch / GPU / network. Later that day the user confirmed launch / F11 / Esc worked; agent did not view Windows, exact GPU / scale / OS remained unknown. Other UI / decoder / network acceptance stayed open.

## 0.1.1 and 0.1.2 probes

0.1.1: selected IPv4, temporary 64-character SHA-256 transfer, new pin after restart, no screen. Historical ZIP build/MacBridge.Receiver-tls-probe-win-x64.zip. 0.1.2 extended listening to 15 minutes, five-second handshake / one active / 16 attempts. Stop / normal close awaits cleanup; forced OS exit / logoff is distinct. Refresh only while stopped, preserve still-present selected IP, no background scan; new listener pin / IP must be transferred. Source changed on Mac / private GitHub, user pulled / ran Windows. Local cancel / open-client / port-reuse / new-identity tests passed within three seconds, not an elapsed 15-minute / UI test.

The user's Wi-Fi laptop later passed real pinned TLS from the Mac, without video / mutual trust acceptance. [TLS record](tls-probe.md).

## 0.1.3 through 0.1.7

0.1.3 persisted Windows CurrentUser identity rather than rotating each start. Explicit trust on both sides enabled mTLS; old ephemeral pin invalid. [Storage and evidence](pairing.md).

0.1.4 introduced Start video receiver, hardware D3D11 / NV12 / Media Foundation native DLL, .NET SDK plus Desktop development with C++ / Windows SDK for source builds. dotnet run builds the DLL; a complete Windows CI artifact needs no compiler to run. First real ten-second fixture: 254 encoded / ACK, display cleanup and user-visible motion confirmed; displayed / GPU / energy not separately measured. [Transport history](video-stream.md). Later continuous-session changes removed daily duration limits; those are not original 0.1.4 behavior.

0.1.5 made video span the full client in F11, hiding title / settings / status and restoring old state with Esc / F11; windowed saved settings collapse. Accept 1080p / 30 or 60, selected on Mac, default 60, full DLL update required. [Full-screen evidence](fullscreen-60fps.md).

0.1.6 added final received / displayed, decoder mean / max, queue / TLS ACK timing in selectable text after Esc. [Timing](video-timing.md).

0.1.7: complete package includes Pairing DLL / ThirdPartyNotices; historical package needed .NET 10 x64 Desktop Runtime. Windows Pair with Mac, Mac Add display, compare / approve six digits both sides; cancel mismatch, explicit replacement of saved peer. Ready advertisement triggers first video automatically; later saved connections select device without copied IP, still verifying TLS identity. Manual fields remain developer diagnostics; discovery never proves trust. Same LAN / local-network / private-firewall access needed; failures never silently create trust.

Source build needs CMake 3.25+ at that stage and downloads pinned UKEY2 dependencies on first build; no runtime Google account / internet service. Initial CI native build took ~8 minutes, hardware-dependent; .cc / .cpp / .lib progress is compilation, not slow app startup. Later builds incremental, packaged apps skip it. [Components / licenses](../pairing/README.md), [pairing acceptance](easy-pairing.md), [continuous sessions](continuous-session.md).

## Visual Studio cache migration — December 3

If video builds but pairing reports missing Visual Studio 17 2022 instance, generated build/pairing-native can retain an old installation. One vswhere selection now drives both: VS 2022 / v143 / generator 17, VS 2026 / v145 / generator 18, explicit x64 / instance path. Prefer that installation's bundled CMake, otherwise verify PATH version; VS 2022 requires CMake 3.25+, VS 2026 requires 4.2+. Missing / old CMake prompts updating Installer's C++ CMake tools without changing PATH.

Generator / platform / instance mismatch removes only reproducible build/pairing-native, including FetchContent sub-build caches, not just top cache. Dependencies may redownload; matching builds remain incremental. Source / certificate / trust untouched.

Opt-in verify_cache_migration runs an invalid old generator / instance then confirms the second build preserves compatible marker / cache. [CMake VS 2026](https://cmake.org/cmake/help/latest/generator/Visual%20Studio%2018%202026.html), [CMAKE_GENERATOR_INSTANCE](https://cmake.org/cmake/help/latest/variable/CMAKE_GENERATOR_INSTANCE.html) read December 3 UTC. CI [47088933374](https://github.com/osmanozbk/MacBridge/actions/runs/47088933374), e6e83bf, passed on actual VS 18 2026 x64 / bundled CMake: mismatch cleared, subsequent cache retained; native / WPF / pairing/socket/protocol/layout passed. Not physical laptop GPU acceptance.

## December 3 daily UI and attempt counter

Ready to connect for saved Mac, Pair with Mac first time, Add display on Mac. Pairing opens receiver; Stop ends listening. Detailed IP / counters / decoder / queue / TLS result moved to selectable diagnostics; F11 / Esc retained and completion / error returns status. Later [minimal design](ui-refresh.md) hides these developer controls by default and does not automatically reveal them on error. [Product stage](product-beta.md) distinguishes historical UI acceptance.

A December 3 counter fix reset the old 16-attempt video quota after authenticated Mac sessions so normal reconnects did not exhaust it; TLS diagnostics retained 15 minutes / 16 total. December 4 subsequently removed the remaining terminal unauthorized-client quota in daily mode. Normal streaming has no 30-minute cutoff. [Current behavior and historical limit audit](continuous-session.md).
