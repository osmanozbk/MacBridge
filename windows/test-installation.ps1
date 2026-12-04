param([Parameter(Mandatory)][string]$Setup)
$ErrorActionPreference = 'Stop'
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge'
if (Test-Path $key) { throw 'Mevcut kurulum var; bu kontrol yalniz temiz CI kullanicisinda calistirilir.' }
$directory = Join-Path ([IO.Path]::GetTempPath()) ('MacBridge install check ' + [Guid]::NewGuid().ToString('N'))
try {
    for ($attempt = 0; $attempt -lt 2; $attempt++) {
        $process = Start-Process -FilePath $Setup -ArgumentList "/S /D=$directory" -Wait -PassThru
        if ($process.ExitCode -ne 0) { throw 'Silent kurulum basarisiz.' }
        foreach ($name in @('MacBridge.Receiver.exe', 'MacBridge.Video.dll', 'MacBridge.Pairing.dll', 'coreclr.dll', 'Uninstall.exe', 'LICENSE.txt',
            'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/LICENSE.TXT',
            'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/THIRD-PARTY-NOTICES.TXT',
            'licenses/dotnet/Microsoft.WindowsDesktop.App.Runtime.win-x64/LICENSE',
            'licenses/dotnet/Microsoft.NETCore.App.Host.win-x64/LICENSE.TXT',
            'licenses/dotnet/Microsoft.NETCore.App.Host.win-x64/THIRD-PARTY-NOTICES.TXT')) {
            if (-not (Test-Path -LiteralPath (Join-Path $directory $name))) { throw "Kurulan dosya eksik: $name" }
        }
        if (-not (Test-Path $key)) { throw 'Kaldirma kaydi eksik.' }
        if ($attempt -eq 0) { Set-Content (Join-Path $directory 'user-note.txt') 'preserve this unrelated file' }
    }
    $uninstall = Join-Path $directory 'Uninstall.exe'
    $process = Start-Process -FilePath $uninstall -ArgumentList '/S' -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw 'Silent kaldirma basarisiz.' }
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    while ((Test-Path $key) -and [DateTime]::UtcNow -lt $deadline) { Start-Sleep -Milliseconds 250 }
    if (Test-Path $key) { throw 'Kaldirma kaydi kaldi.' }
    if (Test-Path (Join-Path $directory 'MacBridge.Receiver.exe')) { throw 'Uygulama kaldirilmadi.' }
    if ((Get-Content (Join-Path $directory 'user-note.txt')) -ne 'preserve this unrelated file') { throw 'Ilgisiz dosya kayboldu.' }
    Write-Host 'PASS: per-user install, reinstall, runtime payload, uninstall and unrelated file preservation'
}
finally {
    if (Test-Path (Join-Path $directory 'Uninstall.exe')) {
        Start-Process (Join-Path $directory 'Uninstall.exe') -ArgumentList '/S' -Wait | Out-Null
    }
    Remove-Item -LiteralPath $directory -Recurse -Force -ErrorAction SilentlyContinue
}
