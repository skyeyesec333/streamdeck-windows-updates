# Install-WindowsUpdates.ps1
# Runs as SYSTEM from Program Files (see Setup-ScheduledTasks.ps1). Installs all
# available updates, logs the result, and leaves a summary (including whether a
# restart is needed) for Start-UpdateButton.ps1 to show.

$root = Split-Path $PSScriptRoot -Parent
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

try {
    Import-Module (Join-Path $root "modules\PSWindowsUpdate") -ErrorAction Stop
    $result = Install-WindowsUpdate -AcceptAll -AutoReboot:$false -Confirm:$false -Verbose -ErrorAction Stop *>&1
    $summary = "$timestamp - Install run complete.`n$($result | Out-String)"
    $title = "Windows Update installed"
    $body = if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired") {
        "Done. A restart is needed to finish installing."
    } else {
        "Done. No restart needed."
    }
} catch {
    $summary = "$timestamp - Install run failed: $($_.Exception.Message)"
    $title = "Windows Update failed"
    $body = $_.Exception.Message
}

$summary | Out-File -FilePath (Join-Path $root "logs\update-install-log.txt") -Encoding utf8
@{ Title = $title; Body = $body } | ConvertTo-Json | Out-File -FilePath (Join-Path $root "logs\Install-result.json") -Encoding utf8
