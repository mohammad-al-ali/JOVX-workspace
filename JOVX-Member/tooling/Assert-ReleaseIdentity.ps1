param(
  [Parameter(Mandatory=$true)][string]$ProjectRoot,
  [Parameter(Mandatory=$true)][string]$ExpectedVersion
)
$ErrorActionPreference = 'Stop'
if ($ExpectedVersion -notmatch '^(\d+\.\d+\.\d+)\+(\d+)$') { throw 'Invalid expected release identity.' }
$versionPattern = [regex]::Escape($Matches[1])
$buildPattern = [regex]::Escape($Matches[2])
$pubspec = Get-Content (Join-Path $ProjectRoot 'pubspec.yaml') -Raw
$config = Get-Content (Join-Path $ProjectRoot 'lib/core/config/jovx_config.dart') -Raw
$buildInfo = Get-Content (Join-Path $ProjectRoot 'lib/core/diagnostics/jovx_build_info.dart') -Raw
if ($pubspec -notmatch "(?m)^version:\s*$versionPattern\+$buildPattern\s*$") { throw 'pubspec release identity mismatch.' }
if ($config -notmatch "appVersion\s*=\s*'$versionPattern'\s*;" -or $config -notmatch "buildNumber\s*=\s*$buildPattern\s*;") { throw 'JovxConfig release identity mismatch.' }
if ($buildInfo -notmatch "version\s*=\s*'$versionPattern'\s*;" -or $buildInfo -notmatch "buildNumber\s*=\s*$buildPattern\s*;") { throw 'JovxBuildInfo release identity mismatch.' }
