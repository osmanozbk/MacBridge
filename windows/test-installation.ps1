param([Parameter(Mandatory)][string]$Setup)
$ErrorActionPreference = 'Stop'
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\MacBridge'
if (Test-Path $key) { throw 'An installation already exists; run this check only with a clean CI user.' }
$directory = Join-Path ([IO.Path]::GetTempPath()) ('MacBridge install check ' + [Guid]::NewGuid().ToString('N'))
try {
    for ($attempt = 0; $attempt -lt 2; $attempt++) {
        $process = Start-Process -FilePath $Setup -ArgumentList "/S /D=$directory" -Wait -PassThru
        if ($process.ExitCode -ne 0) { throw 'Silent installation failed.' }
        foreach ($name in @('MacBridge.Receiver.exe', 'MacBridge.Video.dll', 'MacBridge.Pairing.dll', 'coreclr.dll', 'Uninstall.exe', 'LICENSE.txt',
            'tr/MacBridge.Receiver.resources.dll',
            'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/LICENSE.TXT',
            'licenses/dotnet/Microsoft.NETCore.App.Runtime.win-x64/THIRD-PARTY-NOTICES.TXT',
            'licenses/dotnet/Microsoft.WindowsDesktop.App.Runtime.win-x64/LICENSE')) {
            if (-not (Test-Path -LiteralPath (Join-Path $directory $name))) { throw "Missing installed file: $name" }
        }
        if (-not (Test-Path $key)) { throw 'The uninstall registration is missing.' }
        $expectedIcon = '"' + (Join-Path $directory 'MacBridge.Receiver.exe') + '",0'
        $actualIcon = Get-ItemPropertyValue $key 'DisplayIcon'
        if ($actualIcon -ne $expectedIcon) { throw "The installed app icon is not registered: $actualIcon" }
        $expectedUninstall = '"' + (Join-Path $directory 'Uninstall.exe') + '"'
        if ((Get-ItemPropertyValue $key 'UninstallString') -ne $expectedUninstall) { throw 'The uninstall command path is incorrect.' }
        if ((Get-ItemPropertyValue $key 'QuietUninstallString') -ne ($expectedUninstall + ' /S')) { throw 'The quiet uninstall command path is incorrect.' }
        $shortcutPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'MacBridge\MacBridge.lnk'
        $shell = New-Object -ComObject WScript.Shell
        $shortcut = $shell.CreateShortcut($shortcutPath)
        if ($shortcut.IconLocation -ne ((Join-Path $directory 'MacBridge.Receiver.exe') + ',0')) { throw 'The Start menu icon is missing.' }
        [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shortcut)
        [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($shell)
        if ($attempt -eq 0) { Set-Content (Join-Path $directory 'user-note.txt') 'preserve this unrelated file' }
    }
    $uninstall = Join-Path $directory 'Uninstall.exe'
    $process = Start-Process -FilePath $uninstall -ArgumentList '/S' -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw 'Silent uninstall failed.' }
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    while ((Test-Path $key) -and [DateTime]::UtcNow -lt $deadline) { Start-Sleep -Milliseconds 250 }
    if (Test-Path $key) { throw 'The uninstall registration was not removed.' }
    if (Test-Path (Join-Path $directory 'MacBridge.Receiver.exe')) { throw 'The app was not removed.' }
    if ((Get-Content (Join-Path $directory 'user-note.txt')) -ne 'preserve this unrelated file') { throw 'An unrelated file was removed.' }
    Write-Host 'PASS: per-user install, reinstall, runtime payload, uninstall and unrelated file preservation'
}
finally {
    if (Test-Path (Join-Path $directory 'Uninstall.exe')) {
        Start-Process (Join-Path $directory 'Uninstall.exe') -ArgumentList '/S' -Wait | Out-Null
    }
    Remove-Item -LiteralPath $directory -Recurse -Force -ErrorAction SilentlyContinue
}
