#!/usr/bin/env bash
# Build an obfuscated release AAB for Play Console upload.
# Usage:  ./scripts/build-release-aab.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if [ ! -f secrets.json ]; then
  echo "ERROR: secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys." >&2
  exit 1
fi

flutter build appbundle --release \
  --dart-define-from-file=secrets.json \
  --obfuscate \
  --split-debug-info=symbols

echo ""
echo "Done. AAB: build/app/outputs/bundle/release/app-release.aab"
echo "Upload to Play Console. Keep the /symbols folder private."
