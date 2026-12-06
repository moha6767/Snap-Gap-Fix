# Installs Snap-Gap-Fix for the current user: copies it, adds it to autostart and starts it now.
$ErrorActionPreference = 'Stop'
$target  = Join-Path $env:LOCALAPPDATA 'Programs\Snap-Gap-Fix'
$script  = Join-Path $target 'snap-gap-fix.ps1'
$startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'Snap-Gap-Fix.lnk'
$ps      = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$runArgs = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""

# Stop a running copy so the file can be replaced
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*snap-gap-fix.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

New-Item -ItemType Directory -Force $target | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'snap-gap-fix.ps1') $script -Force

$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($startup)
$lnk.TargetPath  = $ps
$lnk.Arguments   = $runArgs
$lnk.WindowStyle = 7
$lnk.Description = 'Snap-Gap-Fix: closes the gap above snapped windows'
$lnk.Save()

Start-Process $ps -WindowStyle Hidden -ArgumentList $runArgs
Write-Host "Snap-Gap-Fix installed and running."
Write-Host "Program:   $target"
Write-Host "Autostart: $startup"
Write-Host "Log:       $(Join-Path $target 'snap-gap-fix.log')"
