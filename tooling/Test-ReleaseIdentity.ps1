$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$expected = '0.17.67+1767'
$validator = Join-Path $PSScriptRoot 'Assert-ReleaseIdentity.ps1'
& $validator -ProjectRoot $root -ExpectedVersion $expected
$temporary = Join-Path ([System.IO.Path]::GetTempPath()) ('jovx-identity-' + [guid]::NewGuid().ToString('N'))
$files = @('pubspec.yaml', 'lib/core/config/jovx_config.dart', 'lib/core/diagnostics/jovx_build_info.dart')
try {
  foreach ($file in $files) {
    $target = Join-Path $temporary $file
    New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
    Copy-Item (Join-Path $root $file) $target
  }
  foreach ($file in $files) {
    $target = Join-Path $temporary $file
    $original = Get-Content $target -Raw
    foreach ($wrong in @($original.Replace('0.17.67','0.17.58'), $original.Replace('1767','1758'))) {
      Set-Content $target $wrong
      $rejected = $false
      try { & $validator -ProjectRoot $temporary -ExpectedVersion $expected } catch { $rejected = $true }
      if (-not $rejected) { throw "Stale identity accepted in $file" }
    }
    Set-Content $target $original
  }
  & $validator -ProjectRoot $temporary -ExpectedVersion $expected
  Write-Host 'Release identity: valid source accepted; six stale metadata cases rejected.'
} finally {
  Remove-Item $temporary -Recurse -Force
}


