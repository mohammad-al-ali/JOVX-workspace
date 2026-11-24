$ErrorActionPreference = 'Stop'
$src = Split-Path -Parent $MyInvocation.MyCommand.Path
$run = 'C:\JOVX1756RUN'
Write-Host 'Preparing JOVX in a Windows-safe path...'
if (Test-Path $run) { Remove-Item $run -Recurse -Force }
New-Item -ItemType Directory -Path $run | Out-Null
Get-ChildItem -LiteralPath $src -Force | Where-Object { $_.Name -notin @('build','.dart_tool') } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $run -Recurse -Force
}
Set-Location $run
flutter clean
flutter pub get
flutter run
