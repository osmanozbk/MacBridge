$ErrorActionPreference = 'Stop'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw 'Native video icin Visual Studio / Build Tools Desktop development with C++ ve Windows SDK gerekli. windows/README.md dosyasina bakin.' }
$msbuild = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (-not $msbuild) { throw 'Desktop development with C++ ve Windows SDK is yukunu Visual Studio Installer ile ekleyin.' }
$version = [Version](& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationVersion)
$toolset = if ($version.Major -eq 18) { 'v145' } elseif ($version.Major -eq 17) { 'v143' } else { throw 'Visual Studio 2022 veya 2026 C++ Build Tools gerekli.' }
& $msbuild (Join-Path $PSScriptRoot 'native\MacBridge.Video.vcxproj') /p:Configuration=Release /p:Platform=x64 "/p:PlatformToolset=$toolset" /nologo /verbosity:minimal
if ($LASTEXITCODE -ne 0) { throw "Native video derlemesi basarisiz: $LASTEXITCODE" }
