$ErrorActionPreference = 'Stop'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw 'Native video icin Visual Studio / Build Tools Desktop development with C++ ve Windows SDK gerekli. windows/README.md dosyasina bakin.' }
$msbuild = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (-not $msbuild) { throw 'Desktop development with C++ ve Windows SDK is yukunu Visual Studio Installer ile ekleyin.' }
$version = [Version](& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationVersion)
$toolset = if ($version.Major -eq 18) { 'v145' } elseif ($version.Major -eq 17) { 'v143' } else { throw 'Visual Studio 2022 veya 2026 C++ Build Tools gerekli.' }
& $msbuild (Join-Path $PSScriptRoot 'native\MacBridge.Video.vcxproj') /p:Configuration=Release /p:Platform=x64 "/p:PlatformToolset=$toolset" /nologo /verbosity:minimal
if ($LASTEXITCODE -ne 0) { throw "Native video derlemesi basarisiz: $LASTEXITCODE" }

$cmake = Get-Command cmake -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1
if (-not $cmake) {
    $installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    $candidate = Join-Path $installation 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
    if (Test-Path $candidate) { $cmake = $candidate }
}
if (-not $cmake) { throw 'Ilk eslestirme bileseni icin CMake 3.25+ gerekli. Visual Studio Installer ile C++ CMake tools for Windows bilesenini ekleyin.' }
$projectRoot = Split-Path $PSScriptRoot -Parent
$pairingBuild = Join-Path $projectRoot 'build\pairing-native'
& $cmake -S (Join-Path $projectRoot 'pairing') -B $pairingBuild -A x64
if ($LASTEXITCODE -ne 0) { throw 'Eslesme CMake yapilandirmasi basarisiz.' }
& $cmake --build $pairingBuild --config Release --target PairingBoundaryChecks --parallel 4
if ($LASTEXITCODE -ne 0) { throw 'Eslesme bileseni derlenemedi.' }
