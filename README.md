# Japa Counter

A digital mala for mantra japa. Pick a deity, optionally pick one of its
shlokas, then tap or swipe a bead strand to count to 108. Completed malas
are kept day by day in a history screen.

- **Platform:** Android ([Google Play](https://play.google.com/store/apps/details?id=com.parismitaglobalsolutions.japa_counter)),
  live since July 2026. There is no iOS build.
- **Languages:** Hindi (default), English and Gujarati, switchable at any time.
- **Ads:** a single bottom banner, which can be hidden in the counter's menu.
  No full-screen ads.

Contributor and maintainer notes, including the full feature map, design
system and release rules, are in [`CLAUDE.md`](CLAUDE.md).

---

## Features

- **Deity grid** with search across every language, "Continue" cards for
  malas in progress, and a "Suggest a Deity" form.
- **Shlokas:** a deity with one shloka uses it automatically; with several,
  a picker opens, and the choice can be changed mid-mala.
- **Counter:** a vertical bead strand with a glowing sumeru bead, tulsi or
  rudraksha mala styles, vibration with adjustable strength, and a
  completion bell with adjustable volume.
- **History:** completed malas per deity, per day. An optional daily reset
  starts each day's count from zero.
- **Suggest a Deity:** name, shloka, note and an optional photo, sent by
  email from the user's own mail app. Nothing is stored on a server.

## How deities are delivered

Deities, shlokas and images come from the Firebase Remote Config parameter
`gods_json`, so new deities reach users without a store release. Each entry
looks like:

```json
{
  "key": "god_ganesh",
  "image": "https://…/ganesh.jpg",
  "name": { "en": "…", "hi": "…", "gu": "…" },
  "shlokas": [
    {
      "title": { "en": "…", "hi": "…", "gu": "…" },
      "description": { "en": "…", "hi": "…", "gu": "…" },
      "text": { "en": "…", "hi": "…", "gu": "…" }
    }
  ]
}
```

A missing `image` shows a gradient tile. If `gods_json` is empty or invalid,
the app falls back to its built-in list (`kDefaultGods` in
`lib/models/god.dart`). [`firebase/remote_config.json`](firebase/remote_config.json)
is the local backup of the console template; keep it in sync after every
change, and validate the JSON before publishing.

## Built with

- **Flutter** (Dart), Android only.
- **Firebase:** Crashlytics, Analytics, Remote Config, Cloud Messaging.
- **Google Mobile Ads** (banner), **Play in-app update** and **in-app review**.
- **Hive** for counts and history, **SharedPreferences** for settings.
- Poppins with Noto Sans as the fallback for Indic scripts.

## Project layout

```
lib/
  main.dart            app start: Splash → maintenance gate → Home
  models/god.dart      deity and shloka model, gods_json parsing, built-in list
  screens/             home, counter, history, splash, maintenance
  services/            Firebase, ads, Remote Config, storage, settings,
                       sound, notifications, locale, share, update, review
  widgets/             shared UI building blocks
  l10n/app_strings.dart  every user-visible string, per language
  utils/constants.dart   design tokens (colours, spacing, shadows) and config
assets/                logo, fonts, mala bead images, completion sound
firebase/              Remote Config template backup
privacy/               privacy policy (privacy_policy.html is the real one)
scripts/               run and release scripts (.sh, with .ps1 twins for Windows)
```

---

## Getting started

### Prerequisites

- Flutter, newest stable.
- Android Studio, with the Android SDK and its bundled Java.

### Private files

These are git-ignored and never committed. The app will not build for
release without them.

| File | Where it comes from |
|---|---|
| `secrets.json` | Copy [`secrets.example.json`](secrets.example.json) and fill in the real AdMob IDs. |
| `android/app/google-services.json` | Firebase console → Project settings → the Android app. |
| `android/key.properties` | Copy [`android/key.properties.template`](android/key.properties.template) and point it at the upload keystore. Without it, release builds fall back to debug signing, which Play rejects. |

Set `chmod 600` on `secrets.json`, `key.properties` and the keystore.

### Run

```bash
flutter pub get
./scripts/run-dev.sh
```

`run-dev.sh` is `flutter run --dart-define-from-file=secrets.json`, which
injects the build-time secrets.

### Check

```bash
flutter analyze
flutter build apk --debug --dart-define-from-file=secrets.json
```

There are no automated tests yet.

---

## Releasing

```bash
./scripts/build-release-aab.sh
```

This builds an obfuscated AAB at
`build/app/outputs/bundle/release/app-release.aab` and writes its crash
symbols to `symbols/`, overwriting the previous ones. Back up `symbols/`
first and keep it private: it is what turns the obfuscated crash reports of
that release back into readable ones.

Before uploading a build to production, test the release build on a real
phone through Play's internal testing track. Debug builds don't show
problems that only appear after code shrinking.

## Adding a language

1. Add the ISO code to `LocaleService.supported` in
   `lib/services/locale_service.dart`.
2. Add its label in `LocaleService.labelFor`.
3. Translate every key in `lib/l10n/app_strings.dart`.
4. Check the deity names and shlokas in `gods_json` have that language too.

## Privacy

The app's privacy policy is
[`privacy/privacy_policy.html`](privacy/privacy_policy.html).
