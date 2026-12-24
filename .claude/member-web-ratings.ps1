# Local dev helper: runs the member app on the Flutter web dev server and hot-restarts it whenever the file
# .claude/member-web-ratings.reload appears (create it after an edit, then refresh the browser).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$trigger = Join-Path $PSScriptRoot 'member-web-ratings.reload'
if (Test-Path $trigger) { Remove-Item $trigger -Force }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = 'cmd.exe'
$psi.Arguments = '/c flutter --no-version-check run -d web-server --no-pub --web-hostname localhost --web-port 5602 ' +
    '--dart-define=JOVX_API_BASE_URL=http://localhost:5602 --dart-define=JOVX_FIREBASE_ENABLED=false'
$psi.WorkingDirectory = 'D:\Projects\JOVX-workspace\.claude\worktrees\partner-ratings-member\JOVX-Member'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$flutter = [System.Diagnostics.Process]::Start($psi)

try {
    while (-not $flutter.HasExited) {
        if (Test-Path $trigger) {
            Remove-Item $trigger -Force
            $flutter.StandardInput.WriteLine('R')
            $flutter.StandardInput.Flush()
        }
        Start-Sleep -Milliseconds 300
    }
} finally {
    if (-not $flutter.HasExited) { taskkill /PID $flutter.Id /T /F | Out-Null }
}
