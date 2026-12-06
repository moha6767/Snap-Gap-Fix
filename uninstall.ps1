# Removes Snap-Gap-Fix: stops it, removes the autostart entry and the program folder.
$ErrorActionPreference = 'Stop'
$target  = Join-Path $env:LOCALAPPDATA 'Programs\Snap-Gap-Fix'
$startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'Snap-Gap-Fix.lnk'

Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
  Where-Object { $_.CommandLine -like '*snap-gap-fix.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

if (Test-Path $startup) { Remove-Item $startup -Force }
if (Test-Path $target)  { Remove-Item $target -Recurse -Force }
Write-Host "Snap-Gap-Fix removed."
