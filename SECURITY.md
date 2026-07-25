# Security & secrets

## Secrets live OUTSIDE source

- API keys (Pexels, etc.) and AdMob ad unit IDs are injected at build time via
  `--dart-define-from-file=secrets.json`.
- `secrets.json` is **git-ignored**. Never commit it.
- The committed template is `secrets.example.json` (placeholders only).

## First-time setup

1. Copy the template:
   ```
   cp secrets.example.json secrets.json
   ```
2. Fill in real values from Pexels + AdMob.
3. Build with one of the scripts in `scripts/` — they all pass
   `--dart-define-from-file=secrets.json` automatically.

## Remote-Config key rotation

The Pexels key can also be set in Firebase Remote Config (`pexels_api_key`).
Live overrides win, baked value is the fallback. Lets you rotate / kill the
key without shipping a new APK if it gets abused.

## Release signing

Release builds need an upload keystore. Without one Gradle falls back to
the debug keystore and Play Console will reject the upload.

1. Generate once:
   ```
   keytool -genkey -v -keystore ~/.android/upload.jks \
       -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copy `android/key.properties.template` to `android/key.properties` and
   fill in storeFile / keyAlias / passwords.
3. `android/key.properties` and `*.jks` are git-ignored.

## What's actually safe / not safe

- **Safe to bake into the APK:** AdMob app ID + ad unit IDs (public by
  design), Firebase google-services.json (auth is server-side).
- **NOT safe but unavoidable on client:** Pexels API key. Anyone who
  reverse-engineers the APK can extract it. Rotate via Remote Config if
  abuse is detected. The protection that matters is rate-limiting on the
  Pexels side.
- **Never put on client:** anything authoritative (admin tokens, signing
  secrets, payment server keys). Proxy through a backend.

## Obfuscation

Release builds use `--obfuscate --split-debug-info=symbols`. The `symbols/`
folder is git-ignored — keep it private but archive a copy per release so
you can de-obfuscate Crashlytics traces.
