#!/usr/bin/env bash
# Debug run with secrets injected.
# Usage:  ./scripts/run-dev.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if [ ! -f secrets.json ]; then
  echo "ERROR: secrets.json not found. Copy secrets.example.json to secrets.json and fill in your keys." >&2
  exit 1
fi

flutter run --dart-define-from-file=secrets.json
