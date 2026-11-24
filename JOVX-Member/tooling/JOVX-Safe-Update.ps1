param([string]$ApkPath)
$ErrorActionPreference = 'Stop'
$ExpectedSha256 = 'BUILD_SHA256_PENDING'
$ExpectedPackage = 'com.jovx.app'
$ExpectedVersionCode = 1767

function Get-ApkCertificate([string]$Path) {
    $result = & $script:JavaPath -jar $script:ApkSignerJar verify --print-certs $Path 2>&1
    if ($LASTEXITCODE -ne 0) { throw "APK signature verification failed: $Path" }
    $matchesFound = @($result | Select-String 'certificate SHA-256 digest: ([0-9a-fA-F]{64})' | ForEach-Object { $_.Matches[0].Groups[1].Value.ToLowerInvariant() } | Sort-Object -Unique)
    if ($matchesFound.Count -ne 1) { throw 'Could not identify the APK signing certificate.' }
    return $matchesFound[0]
}

$TaskDirectory = $null
try {
    $SdkDirectory = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
    $AdbPath = Join-Path $SdkDirectory 'platform-tools\adb.exe'
    $BuildToolsDirectory = Get-ChildItem (Join-Path $SdkDirectory 'build-tools') -Directory |
        Where-Object { Test-Path (Join-Path $_.FullName 'apksigner.bat') } |
        Sort-Object Name -Descending | Select-Object -First 1
    if (-not (Test-Path $AdbPath) -or -not $BuildToolsDirectory) {
        throw 'Install Android SDK Platform-Tools and Build-Tools in Android Studio first.'
    }
    $script:ApkSignerJar = Join-Path $BuildToolsDirectory.FullName 'lib\apksigner.jar'
    $script:JavaPath = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\java.exe'
    if (-not (Test-Path $script:JavaPath)) {
        $JavaCommand = Get-Command java.exe -ErrorAction SilentlyContinue
        if ($JavaCommand) { $script:JavaPath = $JavaCommand.Source }
    }
    if (-not (Test-Path $script:JavaPath)) { throw 'Java was not found. Open Android Studio and install its bundled runtime.' }
    $AaptPath = Join-Path $BuildToolsDirectory.FullName 'aapt.exe'
    if (-not $ApkPath) {
        Add-Type -AssemblyName System.Windows.Forms
        $Picker = New-Object System.Windows.Forms.OpenFileDialog
        $Picker.Title = 'Select JOVX Member 0.17.67 APK'
        $Picker.Filter = 'Android APK (*.apk)|*.apk'
        $Picker.InitialDirectory = Join-Path $env:USERPROFILE 'Downloads'
        if ($Picker.ShowDialog() -ne 'OK') { exit 0 }
        $ApkPath = $Picker.FileName
    }
    $ApkPath = (Resolve-Path $ApkPath).Path
    if ([IO.Path]::GetExtension($ApkPath) -ne '.apk') { throw 'Select a completed .apk download, not .crdownload or .zip.' }
    if ((Get-FileHash $ApkPath -Algorithm SHA256).Hash.ToLowerInvariant() -ne $ExpectedSha256) {
        throw 'The selected APK does not match this release. Download the complete 0.17.67 APK again.'
    }
    $Badging = & $AaptPath dump badging $ApkPath
    if ($LASTEXITCODE -ne 0 -or ($Badging -join "`n") -notmatch "package: name='$ExpectedPackage' versionCode='$ExpectedVersionCode'") {
        throw 'APK package or version does not match the expected Member release.'
    }
    $NewCertificate = Get-ApkCertificate $ApkPath
    $DeviceLines = @(& $AdbPath devices)
    $DeviceSerials = @($DeviceLines | Where-Object { $_ -match '^\S+\s+device$' } | ForEach-Object { ($_ -split '\s+')[0] })
    if ($DeviceSerials.Count -ne 1) { throw 'Connect one unlocked phone, enable USB debugging, and accept the USB authorization prompt.' }
    $Serial = $DeviceSerials[0]
    $InstalledPaths = @(& $AdbPath -s $Serial shell pm path $ExpectedPackage 2>$null)
    $BasePath = $InstalledPaths | Where-Object { $_ -match '^package:.*base\.apk' } | Select-Object -First 1
    if (-not $BasePath) { $BasePath = $InstalledPaths | Where-Object { $_ -match '^package:' } | Select-Object -First 1 }
    $TaskDirectory = Join-Path ([IO.Path]::GetTempPath()) ('JOVX-update-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $TaskDirectory | Out-Null
    $InstallPath = $ApkPath
    if ($BasePath) {
        $InstalledInfo = (& $AdbPath -s $Serial shell dumpsys package $ExpectedPackage) -join "`n"
        if ($InstalledInfo -match 'versionCode=(\d+)') {
            if ([int64]$Matches[1] -gt $ExpectedVersionCode) { throw 'A newer version is already installed. Downgrading is blocked.' }
        } else { throw 'Could not verify the installed version. Nothing was changed.' }
        $InstalledApk = Join-Path $TaskDirectory 'installed-base.apk'
        & $AdbPath -s $Serial pull ($BasePath.Trim() -replace '^package:', '') $InstalledApk | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Could not read the installed APK. Nothing was changed.' }
        $InstalledCertificate = Get-ApkCertificate $InstalledApk
        if ($InstalledCertificate -ne $NewCertificate) {
            $LocalDebugKey = Join-Path $env:USERPROFILE '.android\debug.keystore'
            $KeyToolPath = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\keytool.exe'
            if (-not (Test-Path $KeyToolPath)) {
                $KeyToolCommand = Get-Command keytool.exe -ErrorAction SilentlyContinue
                if ($KeyToolCommand) { $KeyToolPath = $KeyToolCommand.Source }
            }
            if (-not (Test-Path $LocalDebugKey) -or -not (Test-Path $KeyToolPath)) {
                throw "Signing mismatch. The current app and its data were preserved. Required certificate: $InstalledCertificate"
            }
            $LocalCertificateFile = Join-Path $TaskDirectory 'local-debug.cer'
            $KeyToolArguments = @('-exportcert', '-alias', 'androiddebugkey', '-keystore', ('"' + $LocalDebugKey + '"'), '-storepass', 'android', '-file', ('"' + $LocalCertificateFile + '"'))
            $KeyToolProcess = Start-Process -FilePath $KeyToolPath -ArgumentList $KeyToolArguments -Wait -PassThru -NoNewWindow -RedirectStandardError (Join-Path $TaskDirectory 'keytool-status.txt') -RedirectStandardOutput (Join-Path $TaskDirectory 'keytool-output.txt')
            if ($KeyToolProcess.ExitCode -ne 0 -or -not (Test-Path $LocalCertificateFile)) { throw 'Could not read the local debug certificate. Nothing was changed.' }
            $LocalCertificate = (Get-FileHash $LocalCertificateFile -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($LocalCertificate -ne $InstalledCertificate) {
                throw "The local key also does not match the installed app. The app was preserved. Required certificate: $InstalledCertificate"
            }
            $InstallPath = Join-Path $TaskDirectory 'member-compatible-update.apk'
            & $script:JavaPath -jar $script:ApkSignerJar sign --ks $LocalDebugKey --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out $InstallPath $ApkPath
            if ($LASTEXITCODE -ne 0 -or (Get-ApkCertificate $InstallPath) -ne $InstalledCertificate) { throw 'Compatible signing failed. Nothing was changed.' }
        }
    }
    & $AdbPath -s $Serial install -r $InstallPath
    if ($LASTEXITCODE -ne 0) { throw 'Android rejected the update. The existing app was not removed.' }
    Write-Host 'JOVX Member 0.17.67 installed successfully. Existing app data was preserved.' -ForegroundColor Green
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host 'No uninstall, data clearing, or downgrade was performed.'
    exit 1
} finally {
    if ($TaskDirectory -and (Test-Path $TaskDirectory)) { Remove-Item $TaskDirectory -Recurse -Force }
}


