# Build an obfuscated release Android App Bundle (AAB) for the Play Store.
#
# AAB is what Google Play Console accepts -- it lets Play generate device-
# specific APKs (smaller downloads). Use scripts/build-release.ps1 to make
# a local APK for sideloading instead.
#
# Output:  build/app/outputs/bundle/release/app-release.aab
# Symbols: ./symbols/  (KEEP PRIVATE -- needed to de-obfuscate crash traces)
#
# Usage:   ./scripts/build-release-aab.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

if (-not (Test-Path "$root/secrets.json")) {
    Write-Error "secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys."
}

if (-not (Test-Path "$root/android/key.properties")) {
    Write-Warning "android/key.properties not found. The AAB will be signed with the DEBUG keystore, which Play Console will reject. Copy android/key.properties.template to android/key.properties, generate your upload keystore, and fill in the four values before uploading."
}

Push-Location $root
try {
    flutter build appbundle --release `
        --dart-define-from-file=secrets.json `
        --obfuscate `
        --split-debug-info=symbols

    $aab = "build/app/outputs/bundle/release/app-release.aab"
    if (Test-Path $aab) {
        $sizeMb = [math]::Round((Get-Item $aab).Length / 1MB, 1)
        Write-Host ""
        Write-Host "Built $aab ($sizeMb MB)" -ForegroundColor Green
        Write-Host "Upload this file in Play Console > Release > Production > New release." -ForegroundColor Green
        Write-Host "Keep the /symbols folder private. You need it to de-obfuscate Crashlytics traces." -ForegroundColor Yellow
    } else {
        Write-Error "Build finished but $aab was not produced."
    }
} finally {
    Pop-Location
}
