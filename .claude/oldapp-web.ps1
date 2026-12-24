# Review copy of the Spring-wired partner app (JOVX-apps, apps/member) in the browser.
$ErrorActionPreference = 'Stop'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = 'cmd.exe'
$psi.Arguments = '/c flutter --no-version-check run -d web-server -t lib/main_local.dart --web-hostname localhost --web-port 5621'
$psi.WorkingDirectory = 'D:\Projects\JOVX-apps-review\apps\member'
$psi.UseShellExecute = $false
$flutter = [System.Diagnostics.Process]::Start($psi)
try { $flutter.WaitForExit() } finally { if (-not $flutter.HasExited) { taskkill /PID $flutter.Id /T /F | Out-Null } }
