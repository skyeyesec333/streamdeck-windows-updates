# Check-WindowsUpdates.ps1
# Runs as SYSTEM from Program Files (see Setup-ScheduledTasks.ps1). Checks for
# updates, logs the result, and leaves a summary for Start-UpdateButton.ps1,
# which shows it to you without any special rights.

$root = Split-Path $PSScriptRoot -Parent
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

try {
    Import-Module (Join-Path $root "modules\PSWindowsUpdate") -ErrorAction Stop
    $updates = @(Get-WindowsUpdate -ErrorAction Stop)
    $count = $updates.Count
    if ($count) {
        $titles = ($updates | ForEach-Object { " - $($_.Title)" }) -join "`n"
        $summary = "$timestamp - $count update(s) available:`n$titles"
        $title = "$count Windows update(s) found"
        $body = if ($count -gt 1) { "$($updates[0].Title) (+$($count - 1) more)" } else { $updates[0].Title }
    } else {
        $summary = "$timestamp - No updates available."
        $title = "Windows Update"
        $body = "You're all caught up - no updates available."
    }
} catch {
    $summary = "$timestamp - Check failed: $($_.Exception.Message)"
    $title = "Windows Update check failed"
    $body = $_.Exception.Message
}

$summary | Out-File -FilePath (Join-Path $root "logs\update-check-log.txt") -Encoding utf8
@{ Title = $title; Body = $body } | ConvertTo-Json | Out-File -FilePath (Join-Path $root "logs\Check-result.json") -Encoding utf8
