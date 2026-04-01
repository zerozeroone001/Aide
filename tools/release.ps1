param(
    [ValidateSet("windows")]
    [string]$Target = "windows",
    [string]$BuildName = "0.1.0",
    [string]$BuildNumber = "1"
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$clientDir = Join-Path $repoRoot "client\flutter_app"

if (-not (Test-Path $clientDir)) {
    throw "Flutter client not found: $clientDir"
}

Push-Location $clientDir
try {
    Write-Host "==> Checking Flutter toolchain"
    flutter --version | Out-Null

    if ($Target -eq "windows") {
        Write-Host "==> Enabling desktop target"
        flutter config --enable-windows-desktop

        $windowsRunnerDir = Join-Path $clientDir "windows\runner"
        if (-not (Test-Path $windowsRunnerDir)) {
            Write-Host "==> Generating Windows runner"
            flutter create --platforms=windows .
        }

        Write-Host "==> Installing dependencies"
        flutter pub get

        Write-Host "==> Building Windows release"
        flutter build windows --release --build-name=$BuildName --build-number=$BuildNumber

        $exePath = Join-Path $clientDir "build\windows\x64\runner\Release\flutter_app.exe"
        if (Test-Path $exePath) {
            Write-Host ""
            Write-Host "Build succeeded"
            Write-Host "EXE: $exePath"
        }
        else {
            throw "Build finished but EXE not found: $exePath"
        }
    }
}
finally {
    Pop-Location
}
