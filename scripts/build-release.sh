#!/usr/bin/env bash
# Build an obfuscated release APK with secrets injected - for sideload
# sharing (friends/testers). Obfuscation renames Dart symbols; the
# de-obfuscation map lands in /symbols (git-ignored) so crash traces
# stay readable.
# Usage:  ./scripts/build-release.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if [ ! -f secrets.json ]; then
  echo "ERROR: secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys." >&2
  exit 1
fi

flutter build apk --release \
  --dart-define-from-file=secrets.json \
  --obfuscate \
  --split-debug-info=symbols

echo ""
echo "Done. APK: build/app/outputs/flutter-apk/app-release.apk"
echo "Share that file directly (WhatsApp/Drive). Keep the /symbols folder private."
