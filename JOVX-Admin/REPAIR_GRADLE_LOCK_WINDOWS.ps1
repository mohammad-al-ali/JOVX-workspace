param()

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

function Step([string]$Message) {
  Write-Host "`n== $Message ==" -ForegroundColor Cyan
}

function Run-Checked([string]$Label, [scriptblock]$Command) {
  & $Command
  $ExitCode = $LASTEXITCODE
  if ($ExitCode -ne 0) {
    throw "$Label failed with exit code $ExitCode."
  }
}

$Studio = Get-Process -Name "studio64" -ErrorAction SilentlyContinue
if ($Studio) {
  throw "Close Android Studio completely, then run this script again."
}

$WrapperProperties = Join-Path $Root "android\gradle\wrapper\gradle-wrapper.properties"
$WrapperText = Get-Content $WrapperProperties -Raw
$VersionMatch = [regex]::Match($WrapperText, 'gradle-([0-9]+(?:\.[0-9]+)+)-(?:all|bin)\.zip')
if (-not $VersionMatch.Success) {
  throw "Could not determine the Gradle wrapper version."
}
$GradleVersion = $VersionMatch.Groups[1].Value
$GradleHome = if ([string]::IsNullOrWhiteSpace($env:GRADLE_USER_HOME)) {
  Join-Path $env:USERPROFILE ".gradle"
} else {
  $env:GRADLE_USER_HOME
}

Step "Stop Gradle daemon"
$GradleWrapper = Join-Path $Root "android\gradlew.bat"
& $GradleWrapper --stop
if ($LASTEXITCODE -ne 0) {
  Write-Warning "Gradle could not stop normally because its cache is already damaged. Continuing with the targeted repair."
}

$Stamp = [DateTime]::UtcNow.ToString("yyyyMMdd-HHmmss")
$BackupRoot = Join-Path $Root ".gradle-repair-backup\$Stamp"
New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null

Step "Back up damaged lock state"
$ProjectState = Join-Path $Root ".gradle"
if (Test-Path $ProjectState) {
  Move-Item -LiteralPath $ProjectState -Destination (Join-Path $BackupRoot "project-gradle")
  Write-Host "Backed up project Gradle state."
}

$FileHashes = Join-Path $GradleHome "caches\$GradleVersion\fileHashes"
if (Test-Path $FileHashes) {
  Move-Item -LiteralPath $FileHashes -Destination (Join-Path $BackupRoot "user-fileHashes-$GradleVersion")
  Write-Host "Backed up the Gradle $GradleVersion file hash cache."
}

Step "Recreate clean build state"
Run-Checked "flutter clean" { flutter clean }
Run-Checked "flutter pub get" { flutter pub get }

Write-Host "`nGRADLE LOCK REPAIR COMPLETED" -ForegroundColor Green
Write-Host "Backup: $BackupRoot"
Write-Host "Now run: powershell -NoProfile -ExecutionPolicy Bypass -File .\PREINSTALL_GATE_WINDOWS.ps1"
