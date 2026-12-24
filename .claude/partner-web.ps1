# Dev helper for the partner screens: runs the member app from the partner worktree on the Flutter web dev server.
#   .claude/partner-web.reload   -> hot reload  (keeps the open screen)
#   .claude/partner-web.restart  -> hot restart (back to the first screen)
$ErrorActionPreference = 'Stop'
$reload = Join-Path $PSScriptRoot 'partner-web.reload'
$restart = Join-Path $PSScriptRoot 'partner-web.restart'
foreach ($t in @($reload, $restart)) { if (Test-Path $t) { Remove-Item $t -Force } }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = 'cmd.exe'
$psi.Arguments = '/c flutter --no-version-check run -d web-server --no-pub --web-hostname localhost --web-port 5620 ' +
    '--dart-define=JOVX_API_BASE_URL=http://localhost:5620 --dart-define=JOVX_FIREBASE_ENABLED=false'
$psi.WorkingDirectory = 'D:\Projects\JOVX-partner-shell\JOVX-Member'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$flutter = [System.Diagnostics.Process]::Start($psi)
try {
    while (-not $flutter.HasExited) {
        foreach ($pair in @(@($reload, 'r'), @($restart, 'R'))) {
            if (Test-Path $pair[0]) {
                Remove-Item $pair[0] -Force
                $flutter.StandardInput.WriteLine($pair[1]); $flutter.StandardInput.Flush()
            }
        }
        Start-Sleep -Milliseconds 300
    }
} finally {
    if (-not $flutter.HasExited) { taskkill /PID $flutter.Id /T /F | Out-Null }
}
