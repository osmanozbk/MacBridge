$ErrorActionPreference = 'Stop'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw 'Native video icin Visual Studio / Build Tools Desktop development with C++ ve Windows SDK gerekli. windows/README.md dosyasina bakin.' }
$msbuild = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (-not $msbuild) { throw 'Desktop development with C++ ve Windows SDK is yukunu Visual Studio Installer ile ekleyin.' }
$installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$version = [Version](& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationVersion)
if ($version.Major -eq 18) {
    $toolset = 'v145'; $generator = 'Visual Studio 18 2026'; $minimumCMake = [Version]'4.2.0'
} elseif ($version.Major -eq 17) {
    $toolset = 'v143'; $generator = 'Visual Studio 17 2022'; $minimumCMake = [Version]'3.25.0'
} else { throw 'Visual Studio 2022 veya 2026 C++ Build Tools gerekli.' }

# Prefer the selected VS installation, not an older unrelated cmake.exe on PATH.
$bundledCMake = Join-Path $installation 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
$pathCMake = Get-Command cmake -CommandType Application -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1
$cmake = $null
foreach ($candidate in @($bundledCMake, $pathCMake)) {
    if (-not $candidate -or -not (Test-Path -LiteralPath $candidate)) { continue }
    $cmakeVersionText = & $candidate --version
    if ($LASTEXITCODE -eq 0 -and ($cmakeVersionText | Select-Object -First 1) -match '^cmake version ([0-9]+\.[0-9]+\.[0-9]+)') {
        if ([Version]$Matches[1] -ge $minimumCMake) { $cmake = $candidate; break }
    }
}
if (-not $cmake) { throw "Bu Visual Studio surumu icin CMake $minimumCMake veya ustu gerekli. Visual Studio Installer ile C++ CMake tools for Windows bilesenini kurun/guncelleyin." }

& $msbuild (Join-Path $PSScriptRoot 'native\MacBridge.Video.vcxproj') /p:Configuration=Release /p:Platform=x64 "/p:PlatformToolset=$toolset" /nologo /verbosity:minimal
if ($LASTEXITCODE -ne 0) { throw "Native video derlemesi basarisiz: $LASTEXITCODE" }

$projectRoot = Split-Path $PSScriptRoot -Parent
$pairingBuild = Join-Path $projectRoot 'build\pairing-native'
$cache = Join-Path $pairingBuild 'CMakeCache.txt'
if (Test-Path -LiteralPath $cache) {
    $cached = @{}
    foreach ($line in Get-Content -LiteralPath $cache) {
        if ($line -match '^(CMAKE_GENERATOR|CMAKE_GENERATOR_PLATFORM|CMAKE_GENERATOR_INSTANCE):[^=]+=(.*)$') {
            $cached[$Matches[1]] = $Matches[2]
        }
    }
    $cachedInstance = ([string]$cached['CMAKE_GENERATOR_INSTANCE']).Replace('\', '/').TrimEnd('/')
    $selectedInstance = $installation.Replace('\', '/').TrimEnd('/')
    if ($cached['CMAKE_GENERATOR'] -ne $generator -or $cached['CMAKE_GENERATOR_PLATFORM'] -ne 'x64' -or $cachedInstance -ne $selectedInstance) {
        Write-Host 'Visual Studio secimi degisti; yalniz build/pairing-native derleme onbellegi yeniden olusturuluyor.'
        # FetchContent sub-builds can also contain the old generator/instance.
        # This fixed generated directory contains no app identity or source files.
        Remove-Item -LiteralPath $pairingBuild -Recurse -Force
    }
}
Write-Host "Eslesme derlemesi: $generator, x64; CMake: $cmake"
& $cmake -S (Join-Path $projectRoot 'pairing') -B $pairingBuild -G $generator -A x64 "-DCMAKE_GENERATOR_INSTANCE=$installation"
if ($LASTEXITCODE -ne 0) { throw 'Eslesme CMake yapilandirmasi basarisiz.' }
& $cmake --build $pairingBuild --config Release --target PairingBoundaryChecks --parallel 4
if ($LASTEXITCODE -ne 0) { throw 'Eslesme bileseni derlenemedi.' }
