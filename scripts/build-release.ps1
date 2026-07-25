# Build an obfuscated release APK with secrets injected.
# Obfuscation (--obfuscate) renames Dart symbols; --split-debug-info writes the
# de-obfuscation map to /symbols (git-ignored) so you can still read crash traces.
# Usage:  ./scripts/build-release.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path "$root/secrets.json")) {
    Write-Error "secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys."
}
Push-Location $root
try {
    flutter build apk --release `
        --dart-define-from-file=secrets.json `
        --obfuscate `
        --split-debug-info=symbols
    Write-Host "`nDone. APK in build/app/outputs/flutter-apk/. Keep the /symbols folder private." -ForegroundColor Green
} finally {
    Pop-Location
}
