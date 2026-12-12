# App Template v2

Reusable Flutter starter — **Firebase + AdMob + i18n + notifications +
in-app update/review + progressive image loader + senior-friendly UI
patterns**, all wired and tested in production (extracted from the
Shayari app).

The goal: skip 1–2 weeks of plumbing on every new app. Copy this
folder, swap branding, build features.

---

## What's already built

See [`CLAUDE.md`](CLAUDE.md) for the **complete inventory**. Highlights:

- **Crash + analytics** — `AppLog` facade over Crashlytics + Firebase
  Analytics with breadcrumbs and screen tracking.
- **Remote Config** — maintenance mode, force update, your custom flags.
- **Notifications** — local daily-reminder scaffold + FCM with
  foreground rendering.
- **AdMob** — banner widget + frequency-capped interstitial with
  test-device protection.
- **In-app update + in-app review** — both wired with happy-moment
  counter.
- **Multi-language (4 langs by default)** — Hindi (default), English,
  Gujarati, Assamese. Instant runtime switching via popup.
- **Progressive image loader** — Instagram-style blur→sharp for any
  remote image.
- **Global loader** — app-wide blocking spinner you can call from
  anywhere (`Loader.show()` / `Loader.hide()` / `Loader.wrap()`).
- **Splash with version** — animated logo + auto-detected app version.
- **Maintenance gate** — Remote-Config-driven full-screen takeover.
- **Senior-friendly UI patterns** — large tap targets, icon+label
  buttons, no bottom overflow.
- **Play-Store-compliant manifest** — media permissions stripped via
  `tools:node="remove"` (passes the "Photo and Video Permissions"
  policy out of the box).
- **Privacy policy** — HTML + Markdown templates with placeholders.
- **Release build scripts** — `run-dev.sh`, `build-release.sh`,
  `build-release-aab.sh` (macOS/Linux), with `.ps1` twins for Windows.

---

## Bootstrap a new app from this template (10–15 min)

### 1. Copy the template

```bash
cp -r app_template_v2/ my_new_app/
cd my_new_app/
```

### 2. Pick names

- **Dart package** (snake_case) — edit `pubspec.yaml` line `name:`.
- **Android package** (reverse-DNS) — see "Renaming the app" below.

### 3. Replace the brand assets

- `assets/app_logo.png` — used in splash + launcher icon.
- `android/app/src/main/res/drawable/ic_notification.xml` — monochrome
  silhouette for notifications. Customise path data to your brand glyph.
- `android/app/src/main/res/values/colors.xml` →
  `notification_color`.
- `AppColors` in `lib/utils/constants.dart` — primary, secondary, etc.

### 4. Set up Firebase

1. https://console.firebase.google.com → new project.
2. Add an Android app with your real package name.
3. Download `google-services.json` → drop into `android/app/`.
4. Enable Analytics, Crashlytics, Remote Config, Cloud Messaging.

### 5. Set up AdMob

1. https://apps.admob.com → new app + 1 Banner + 1 Interstitial unit.
2. Replace the test app ID in `AndroidManifest.xml`
   (`com.google.android.gms.ads.APPLICATION_ID`).
3. Copy `secrets.example.json` → `secrets.json` and fill in the 3
   AdMob IDs.
4. Add your dev device ID to `AdConfig.testDeviceIds` so YOU see test
   ads even with real unit IDs configured.

### 6. Set up release signing

Generate the keystore in your home folder. Back it up to USB + cloud:
losing it locks you out of your own app forever. `keytool` comes with
Android Studio's bundled Java.

```bash
keytool -genkey -v -keystore ~/my-app-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias myapp
```

Then `chmod 600 ~/my-app-release-key.jks`, copy
`android/key.properties.template` → `android/key.properties`
(`chmod 600` it too) and fill in the four values. `storeFile` takes the
keystore's absolute path, for example `/Users/<you>/my-app-release-key.jks`.

### 7. Privacy policy

Open `privacy/privacy_policy.html` and find-and-replace these
placeholders:

- `{{APP_NAME}}` — e.g. "My App"
- `{{PACKAGE_NAME}}` — e.g. `com.you.myapp`
- `{{DEVELOPER_NAME}}` — your company / your name
- `{{CONTACT_EMAIL}}` — support email
- `{{EFFECTIVE_DATE}}` — today
- `{{THIRD_PARTY_API}}` — only if you use one beyond Firebase+AdMob

Host on GitHub Pages (free, 10 min — see `CLAUDE.md`) → paste URL into
Play Console → App content → Privacy policy.

### 8. First run

```bash
flutter pub get
flutter pub run flutter_launcher_icons   # regenerate launcher icons
./scripts/run-dev.sh                     # launches with secrets.json
```

You should see your splash → home stub. Now build YOUR features inside
`lib/screens/home_screen.dart`.

---

## Commands

```
flutter pub get
flutter analyze
flutter run --dart-define-from-file=secrets.json    # or ./scripts/run-dev.sh
./scripts/build-release-aab.sh                      # for Play Console
```

On Windows, use the `.ps1` twins in `scripts/` instead.

---

## Add a new language

1. Add the ISO code to `LocaleService.supported` in
   `lib/services/locale_service.dart`.
2. Add a human label in `LocaleService.labelFor`.
3. Translate every key in `lib/l10n/app_strings.dart`.
4. The language picker in the AppBar picks it up automatically.

To change the **default** language: edit `LocaleService._default`.

---

## Renaming the app

Find-replace across the project (exclude `build/`, `.dart_tool/`,
`android/.gradle/`):

- `pubspec.yaml` → `name:`
- `android/app/build.gradle.kts` → `namespace` + `applicationId`
- `android/app/src/main/AndroidManifest.xml` → `android:label`
- `android/app/src/main/kotlin/com/.../template_app/MainActivity.kt`
  — both the `package` line AND the folder path.
- `lib/services/share_app_service.dart` → `_packageName` constant.
- `lib/main.dart` → `MaterialApp(title: 'App Template', ...)`.
- `lib/l10n/app_strings.dart` → `app_name`, `share_app_subject`.
- `lib/screens/splash_screen.dart` → wordmark Text.

---

## Pre-launch checklist

See the comprehensive checklist in [`CLAUDE.md`](CLAUDE.md) under
**"Pre-launch checklist"**. The condensed version:

1. Keystore generated + backed up + `key.properties` filled.
2. Real Firebase project + `google-services.json` in place.
3. Real AdMob IDs in `secrets.json` + Manifest App ID updated.
4. Privacy policy hosted at a public URL.
5. 5 phone screenshots ready.
6. Short + long descriptions written.
7. `./scripts/build-release-aab.sh` produces a clean AAB.
8. Tested release AAB on real device (not just debug).
9. Crashlytics dashboard enabled, test crash verified.
10. Internal testing track set up, 3+ days of testing.
