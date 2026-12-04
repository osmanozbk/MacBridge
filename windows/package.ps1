param([switch]$SkipBuild)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$payload = Join-Path $root 'build\windows-x64'
$output = Join-Path $root 'build\distribution'
if (-not $SkipBuild) {
    & dotnet publish (Join-Path $PSScriptRoot 'MacBridge.Receiver.csproj') -c Release -r win-x64 --self-contained true -o $payload
    if ($LASTEXITCODE -ne 0) { throw 'Windows publish basarisiz.' }
}
foreach ($required in @('MacBridge.Receiver.exe', 'MacBridge.Video.dll', 'MacBridge.Pairing.dll', 'coreclr.dll', 'LICENSE.txt', 'ThirdPartyNotices.txt',
    'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/LICENSE.TXT',
    'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/THIRD-PARTY-NOTICES.TXT',
    'licenses/dotnet/Microsoft.WindowsDesktop.App.Runtime.win-x64/LICENSE',
    'licenses/dotnet/Microsoft.NETCore.App.Host.win-x64/LICENSE.TXT',
    'licenses/dotnet/Microsoft.NETCore.App.Host.win-x64/THIRD-PARTY-NOTICES.TXT')) {
    if (-not (Test-Path -LiteralPath (Join-Path $payload $required))) { throw "Paket dosyasi eksik: $required" }
}
$makensis = (Get-Command makensis -ErrorAction SilentlyContinue).Source
if (-not $makensis) { $makensis = Join-Path ${env:ProgramFiles(x86)} 'NSIS\makensis.exe' }
if (-not (Test-Path -LiteralPath $makensis)) { throw 'Paketlemek icin NSIS 3.11+ gerekli; uygulamayi calistirmak icin gerekmez.' }
[xml]$project = Get-Content (Join-Path $PSScriptRoot 'MacBridge.Receiver.csproj')
$version = [string]$project.Project.PropertyGroup.Version
New-Item -ItemType Directory -Force $output | Out-Null
$removeFiles = Join-Path $root 'build\windows-uninstall-files.nsh'
$lines = @()
foreach ($file in Get-ChildItem -LiteralPath $payload -Recurse -File) {
    $relative = $file.FullName.Substring($payload.Length + 1)
    if ($relative -match '[\r\n"$]') { throw 'Desteklenmeyen paket dosya adi.' }
    $lines += 'Delete "$INSTDIR\' + $relative + '"'
}
foreach ($directory in (Get-ChildItem -LiteralPath $payload -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending)) {
    $relative = $directory.FullName.Substring($payload.Length + 1)
    if ($relative -match '[\r\n"$]') { throw 'Desteklenmeyen paket klasor adi.' }
    $lines += 'RMDir "$INSTDIR\' + $relative + '"'
}
$lines | Set-Content -LiteralPath $removeFiles -Encoding utf8
$setup = Join-Path $output "MacBridge-$version-win-x64-Setup.exe"
& $makensis /V2 "/DROOT=$root" "/DPAYLOAD=$payload" "/DOUTPUT=$setup" "/DVERSION=$version" "/DREMOVEFILES=$removeFiles" (Join-Path $PSScriptRoot 'installer.nsi')
if ($LASTEXITCODE -ne 0) { throw 'Windows installer derlenemedi.' }
$zip = Join-Path $output "MacBridge-$version-win-x64-portable.zip"
Compress-Archive -Path (Join-Path $payload '*') -DestinationPath $zip -Force
@($setup, $zip) | ForEach-Object {
    [pscustomobject]@{ name = [IO.Path]::GetFileName($_); bytes = (Get-Item -LiteralPath $_).Length; sha256 = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash }
} | ConvertTo-Json | Set-Content (Join-Path $output "MacBridge-$version-win-x64.json")
Write-Host "Hazir: $setup"
