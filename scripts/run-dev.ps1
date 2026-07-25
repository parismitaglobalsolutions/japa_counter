# Run the app in debug with secrets injected from the git-ignored secrets.json.
# Usage:  ./scripts/run-dev.ps1
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path "$root/secrets.json")) {
    Write-Error "secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys."
}
Push-Location $root
try {
    flutter run --dart-define-from-file=secrets.json
} finally {
    Pop-Location
}
