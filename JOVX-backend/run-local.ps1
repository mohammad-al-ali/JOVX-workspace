# Starts the backend locally with the settings in .env (template: README.md, "التشغيل المحلي بملف .env").
# The values live only in this process: nothing is written to the system environment.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$envFile = Join-Path $PSScriptRoot '.env'
if (-not (Test-Path $envFile)) {
    Write-Error "No .env file next to this script. Create it with DB_URL, DB_USERNAME and DB_PASSWORD (template in README.md)."
}

foreach ($line in Get-Content $envFile -Encoding UTF8) {
    $text = $line.Trim()
    if ($text -eq '' -or $text.StartsWith('#')) { continue }
    $at = $text.IndexOf('=')
    if ($at -lt 1) { continue }
    [Environment]::SetEnvironmentVariable($text.Substring(0, $at).Trim(), $text.Substring($at + 1).Trim(), 'Process')
}

foreach ($name in 'DB_URL', 'DB_USERNAME', 'DB_PASSWORD') {
    $value = [Environment]::GetEnvironmentVariable($name, 'Process')
    if ([string]::IsNullOrWhiteSpace($value) -or $value.Contains('<')) {
        Write-Error "$name is not set in .env."
    }
}

# Show where we connect, without credentials.
$target = $env:DB_URL -replace '^jdbc:postgresql://', '' -replace '\?.*$', ''
Write-Host "Starting JOVX backend against $target as $($env:DB_USERNAME) (migrations are NOT applied on startup)."

& .\mvnw.cmd spring-boot:run '-Dspring-boot.run.profiles=local-postgres'
