# Start-UpdateButton.ps1
# What a Stream Deck button runs, with your normal rights: starts the matching
# scheduled task, waits for its result, and shows the GIF and notifications.

param(
    [Parameter(Mandatory)]
    [ValidateSet("Check", "Install")]
    [string]$Action
)

$root = Split-Path $PSScriptRoot -Parent
$taskName = "StreamDeck-${Action}Updates"
$resultPath = Join-Path $root "logs\$Action-result.json"
Import-Module (Join-Path $root "modules\BurntToast") -ErrorAction SilentlyContinue

function Show-Toast {
    param([string]$Title, [string]$Body)
    Write-Output "$Title - $Body"
    try { New-BurntToastNotification -Text $Title, $Body -ErrorAction Stop } catch { }
}

function Show-GifPopup {
    param([string]$Name)
    $popup = Join-Path $PSScriptRoot "Show-GifPopup.ps1"
    $gif = Join-Path $root "gif\$Name"
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList @(
        "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File", "`"$popup`"", "-GifPath", "`"$gif`""
    )
}

$started = Get-Date
schtasks.exe /run /tn $taskName | Out-Null
if ($LASTEXITCODE -ne 0) {
    Show-Toast "Windows Update" "Couldn't start $taskName. Run Setup-Elevated.bat as administrator again."
    exit 1
}
if ($Action -eq "Check") { Show-GifPopup "space-force-microsoft.gif" }
else { Show-Toast "Windows Update" "Installing updates - this may take a few minutes..." }

# Wait for a result newer than this press. Give up once the task has been
# stopped for 20 seconds without leaving one.
$idleSince = Get-Date
$result = $null
while (-not $result) {
    Start-Sleep -Seconds 1
    $file = Get-Item -LiteralPath $resultPath -ErrorAction SilentlyContinue
    if ($file -and $file.LastWriteTime -gt $started) {
        try { $result = Get-Content -LiteralPath $resultPath -Raw -ErrorAction Stop | ConvertFrom-Json } catch { }
    }
    if ((Get-ScheduledTask -TaskName $taskName).State -in "Running", "Queued") { $idleSince = Get-Date }
    if (-not $result -and ((Get-Date) - $idleSince).TotalSeconds -gt 20) {
        Show-Toast "Windows Update" "The update task stopped without a result."
        exit 1
    }
}

if ($Action -eq "Install" -and $result.Title -notlike "*failed*") { Show-GifPopup "clapping.gif" }
Show-Toast $result.Title $result.Body
