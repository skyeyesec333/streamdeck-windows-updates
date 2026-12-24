# Setup-ScheduledTasks.ps1
# Run this ONCE as Administrator (and again after changing any script or GIF).
#
# The update work needs full rights, so everything it runs must sit where only
# an administrator can change it. This copies the scripts, GIFs and two pinned
# modules into Program Files, then registers the two tasks to run from there.
#
# The tasks run as SYSTEM, not as you: a task running as you with the highest
# privileges would still pick up environment settings any program can change.
# Signed-in users can start the two tasks, but not edit them.

$ErrorActionPreference = "Stop"

$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Run this as Administrator: right-click streamdeck\Setup-Elevated.bat and choose 'Run as administrator'."
}

$modules = @{ PSWindowsUpdate = "2.2.1.5"; BurntToast = "1.1.0" }
$source = Split-Path $PSScriptRoot -Parent
$target = Join-Path ([Environment]::GetFolderPath("ProgramFiles")) "StreamDeckWindowsUpdates"
$powershell = Join-Path ([Environment]::GetFolderPath("System")) "WindowsPowerShell\v1.0\powershell.exe"

if ($source -eq $target) { throw "Run setup from your copy of the repo, not from $target." }

if (Get-ScheduledTask -TaskName "StreamDeck-*Updates" -ErrorAction SilentlyContinue | Where-Object State -eq "Running") {
    throw "An update check or install is running. Wait for it to finish, then run setup again."
}
# Close any popup or button script still open, so its files can be replaced.
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like "*$target\scripts\*" } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; Wait-Process -Id $_.ProcessId -Timeout 5 -ErrorAction SilentlyContinue }

# Replace the installed copy, keeping its logs. New files take Program Files'
# own permissions: administrators can change them, everyone else can only read.
foreach ($folder in "scripts", "gif", "modules") {
    $path = Join-Path $target $folder
    if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
    New-Item -ItemType Directory -Path $path -Force | Out-Null
}
New-Item -ItemType Directory -Path (Join-Path $target "logs") -Force | Out-Null
foreach ($file in "Check-WindowsUpdates.ps1", "Install-WindowsUpdates.ps1", "Start-UpdateButton.ps1", "Show-GifPopup.ps1") {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination (Join-Path $target "scripts")
}
Copy-Item -Path (Join-Path $source "gif\*.gif") -Destination (Join-Path $target "gif")

Write-Host "Downloading the two PowerShell modules..."
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
foreach ($name in $modules.Keys) {
    Save-Module -Name $name -RequiredVersion $modules[$name] -Repository PSGallery -Path (Join-Path $target "modules") -Force
}

$principal = New-ScheduledTaskPrincipal -UserId "S-1-5-18" -LogonType ServiceAccount -RunLevel Highest
$service = New-Object -ComObject Schedule.Service
$service.Connect()
foreach ($action in "Check", "Install") {
    $name = "StreamDeck-${action}Updates"
    $script = Join-Path $target "scripts\$action-WindowsUpdates.ps1"
    $run = New-ScheduledTaskAction -Execute $powershell -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$script`""
    Register-ScheduledTask -TaskName $name -Action $run -Principal $principal -Force | Out-Null
    # SYSTEM and administrators: full control. Signed-in users: read and start.
    $service.GetFolder("\").GetTask($name).SetSecurityDescriptor("D:P(A;;FA;;;SY)(A;;FA;;;BA)(A;;GRGX;;;IU)", 0)
}

Write-Host "Done. Installed to $target"
Write-Host "Point your Stream Deck buttons at the two Run-*.bat files in the streamdeck folder."
