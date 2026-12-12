# CLAUDE.md

Handover for future Claude Code sessions on **Japa Counter**. Read this first.
Last refreshed: 2026-12-12, on the Mac, right after the move from the Windows PC.
The project now lives only on the Mac, at `~/Documents/GitHub/japa_counter`; the
Windows copy is a spare that is no longer built or committed from.

## What this app is

**Japa Counter** — a Flutter Android app: a digital mala for mantra japa. The user
picks a deity, optionally picks one of its shlokas, then taps or swipes a vertical
bead strand to count to 108. Completed malas are kept per day in a history screen.
UI in Hindi (default), English and Gujarati. Ad-supported (bottom banner only).

- **Package:** `com.parismitaglobalsolutions.japa_counter`
- **Live:** v1.0.0+1 on Google Play since **2026-07-24** (Android only, no `ios/`
  folder).
- **Repo:** `github.com/parismitaglobalsolutions/japa_counter` — **public**. Never
  commit secrets, personal details or machine paths here.
- **Origin:** built on an internal template extracted from the Shayari app. The
  platform services below (AppLog, Remote Config, maintenance gate, updates, ads,
  notifications, locale) come from it; everything else is Japa Counter's own.

## Branches — read before building or releasing

| Branch | What it holds |
|---|---|
| `main` | Source of the **live** 1.0.0+1 release. Keep it that way until a newer release is phone-tested. Its Gradle 8.14 does **not** run on the Mac's Java 25, so `main` no longer builds on the Mac as it is. |
| `toolchain-upgrade` | `main` + the Mac toolchain (pushed 2026-12-12): Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20, `kotlin { compilerOptions { jvmTarget = JVM_17 } }`, `flutter_email_sender` 7 → 8 (AGP 9 rejected 7.0.0's compileSdk 33; same Dart and Android code). Debug APK and release AAB build, signed with the same upload key. **Not yet phone-tested.** |
| `notifications` | Untested work, **not yet on a real phone**: announcement push links, idle usage reminder (`android_alarm_manager_plus`, reboot-survival via `RECEIVE_BOOT_COMPLETED`), generic notification pre-prompt with a separate daily-reminder toggle, notifications-off banner on Home (MethodChannel deep link in `MainActivity.kt`), analytics parameter fixes, parallel startup, `pubspec.lock` tracked, deities Shani/Mahaperiyava/Sitaram/Chandra in `firebase/remote_config.json`. |

Before merging `notifications` into `main` or shipping it: build a **release** AAB and
test it on a real phone (reminder firing, reboot survival, the settings deep link,
link-carrying pushes in foreground/background/killed states).

Before merging `toolchain-upgrade` into `main`: test a **release** build from it on a
real phone (Play internal testing): ads, Remote Config deities and images, the counter's
vibration and completion bell, in-app update, notifications, and "Suggest a Deity" with
a photo attached (its email plugin changed). `notifications` is still on the old
toolchain: merge `toolchain-upgrade` into it before building it on the Mac.

**Tool rule (owner's decision, 2026-12-12):** use the Mac's newest installed tools, and
install the newest stable release of anything missing. Never install old versions
(no FVM pin to an old Flutter, no `openjdk@17/21` to keep an old Gradle alive);
upgrade the project instead, on its own branch, and phone-test a release build before
merging.

## Hard rules for Claude

1. **Don't rebuild what's listed below.** It works in production. Read first, extend
   only when needed.
2. **Boot path is Splash → MaintenanceGate → HomeScreen.** Don't add screens above
   HomeScreen in the route stack.
3. **Every screen pushed via `Navigator.push` wraps its `build()` in
   `ValueListenableBuilder<String>(valueListenable: LocaleService.locale, …)`**, or it
   won't react to language changes (pushed routes don't inherit MaterialApp's rebuild).
4. **Never add `READ_MEDIA_*` / `READ_EXTERNAL_STORAGE` permissions.** They're
   stripped via `tools:node="remove"` to pass Play's Photo and Video Permissions
   policy; `image_picker` then uses the Android Photo Picker, which needs none.
5. **Never put real keys in source.** Build-time values come from `secrets.json`
   (git-ignored) via `--dart-define-from-file=secrets.json`; remotely rotatable ones
   also go through `RemoteConfigService`.
6. **All user-visible strings go through `tr('key')`** (`lib/services/locale_service.dart`,
   table in `lib/l10n/app_strings.dart`). Never hardcode user-facing text.
7. **Comments explain WHY, never WHAT.** Match the existing register.
8. **Ask before launching an emulator or running a device/profile build.**

## The app's own features

### Deities and shlokas (Remote Config driven)
- `RemoteConfigService.godsJson` holds the `gods_json` parameter: a JSON array of
  `{key, image, name:{en,hi,gu}, shlokas:[{title, description, text}]}` where each of
  title/description/text is an `{en,hi,gu}` map. Missing `image` → gradient tile.
- `lib/models/god.dart`: `God` / `Shloka`, `parseGods()` (memoized on the raw string —
  the counter screen re-reads it on every bead tap). Empty or invalid JSON falls back
  to `kDefaultGods` (11 built-in keys, names from `app_strings.dart`).
- One shloka → used automatically. Two or more → `ShlokaPicker`
  (`lib/widgets/shloka_picker.dart`). The choice is stored per god for the current
  mala (`JapaStore.shlokaIndexFor`), cleared on completion or reset, changeable
  mid-mala with the "Change Shloka" pill.
- Deity images are hosted at
  `https://parismitaglobalsolutions.com/apps/japa_counter/gods/<name>.jpg|png`.
- **`firebase/remote_config.json` is the local backup of the console template.** Keep
  its `gods_json` in sync with the console after every change.

### Screens
- **Home** (`home_screen.dart`): editorial header, search (names in every language;
  long names scroll via `MarqueeText`, which only animates when the text overflows),
  "Continue" cards for in-progress or last-opened gods (still shown after a daily
  reset, as `0/108`), 2-column deity grid (`childAspectRatio: 0.92`), "Suggest a
  Deity" tile, left `Drawer` (history, share, daily-mala-reset toggle with confirm
  dialog, language).
- **Counter** (`counter_screen.dart`, the largest file): vertical bead strand with a
  glowing sumeru bead, tap/swipe to count, mala styles `tulsi` and `rudraksha`
  (`assets/mala/`), shloka card, Reset pill with confirm, right `endDrawer` "Menu":
  vibration on/off + strength slider, completion bell on/off + volume slider, hide ads.
- **History** (`history_screen.dart`): day-wise completed malas per god.
- **Maintenance**: see platform services.

### Local data
- `JapaStore` (`lib/services/japa_store.dart`, Hive): box `japa_state` (per-god count,
  count day, shloka index, last-opened god) and box `japa_history` (`yyyy-MM-dd` →
  `{godKey: malas}`). `countFor()` honours the daily-reset setting; `rawCountFor()`
  ignores it (used by the Continue row).
- `SettingsService` (SharedPreferences): vibration + strength, hide ads, daily mala
  reset, completion sound + volume.
- `SoundService` plays `assets/sounds/mala_complete.mp3` on the 108th bead. Every call
  is wrapped with a 4 s timeout, so a missing asset or no audio device never crashes.

### Suggest a Deity
Bottom sheet: name, shloka, note, optional photo (Photo Picker, `maxWidth 1600`). Sends
via `flutter_email_sender` (the photo goes as an attachment) to
`RemoteConfigService.supportEmail` (default `japacounter.app@gmail.com`), falling back
to `mailto:` (no attachment) and finally to copying the address. Nothing is stored on
any server.

## Content operations: answering a deity request

Requests arrive by email as `God / Goddess: … / Shloka: … / App language: …`.
1. If no real shloka is given, propose well-known ones (2–3 for the picker is fine)
   and have the owner verify the scripture wording.
2. **Image:** match the style of the existing tiles. For a **real person** (for example
   Mahaperiyava), ask the requester to confirm the image first: devotees know the real
   face. Downloaded artwork may be someone else's copyright; prefer self-generated
   images. Clean small overlays (share/heart icons) before upload.
3. Upload the image to `…/apps/japa_counter/gods/`, open the URL to confirm it loads.
4. Add the entry to `gods_json` in the Firebase console. Validate the full JSON (for
   example on jsonlint.com) before **Publish**: one bad comma breaks the list for
   everyone. Then update `firebase/remote_config.json` to match.
5. Reply in the "Team Japa Counter" voice (a small team, not "I"), short, thanking
   them, listing what was added, and telling them to **close the app from Recents and
   reopen it** to see it now (Remote Config caches for 1 h otherwise). Reply in the
   requester's language if asked.

## Platform services (from the template)

- **Crash + analytics** — `AppLog` (`analytics_service.dart`): `init()` boots Firebase
  and routes Flutter/async errors to Crashlytics; `event(name, params)` logs to
  Analytics + a Crashlytics breadcrumb; `screen(name)`, `setKey(k, v)`,
  `error(e, s, reason:)`. Debug prints are compiled out of release.
  The activation event is **`mala_complete`** (`{god}`), not `first_open`.
- **Remote Config** (`remote_config_service.dart`): `maintenance_mode`,
  `maintenance_message`, `force_update`, `gods_json`, `support_email`,
  `pixabay_api_key` (dead plumbing, nothing uses it). 1 h cache in release, 0 in
  debug; realtime updates via `onConfigUpdated`; `refresh()` bypasses the cache.
- **Maintenance gate** (`maintenance_screen.dart`): `MaintenanceGate` swaps the app for
  `MaintenanceScreen` while `maintenance_mode` is true; "Try again" calls `refresh()`.
- **In-app update** (`update_service.dart`): IMMEDIATE when `force_update` is true,
  else FLEXIBLE. Called from Home's first frame.
- **Rate the app** (`review_service.dart`, `feedback_dialog.dart`): shows after 3
  `ReviewService.recordShare()` calls — **nothing calls it yet**, so the prompt never
  appears. Hook it to a happy moment (for example a completed mala) when wanted.
- **Ads** (`ad_service.dart`): banner only (`BannerAdWidget`, hidden by the hide-ads
  setting). Real IDs come from `secrets.json`; test units are the fallback.
  `AdConfig.testDeviceIds` must list every developer device. `InterstitialAdService`
  exists but is deliberately never called: full-screen ads break the meditative flow.
- **Notifications** on `main`: `notification_service.dart` (local, channel
  `daily_morning`, icon `@drawable/ic_notification` — a mala-bead ring) and
  `messaging_service.dart` (FCM, topic `all_users`, foreground re-render on channel
  `fcm_foreground`). Home asks once (`_maybeAskNotify`); **on `main` a "yes" grants the
  permission but never schedules the daily reminder** — fixed on `notifications`.
- **Languages:** `LocaleService.supported = ['hi', 'en', 'gu']`, default `hi`.
  `app_strings.dart` also carries Assamese (`as`) strings, but `as` is not selectable.
  Fonts: Poppins, with NotoSans as `fontFamilyFallback` for Indic scripts.
- **Share** (`share_app_service.dart`): localized text + Play link.
- **Splash** (`splash_screen.dart`): ~1.4 s logo animation, shows the app version.
- **Global loader** (`global_loader.dart`) and **ProgressiveImage**
  (`progressive_image.dart`) for remote images.

## Android setup

- Firebase Crashlytics + Google Services Gradle plugins; R8 minify + resource shrink in
  release (`proguard-rules.pro`).
- Signing: `android/key.properties` (git-ignored, `chmod 600`) → keystore
  `~/japa_counter_key.jks` (`chmod 600`; its `storeFile` line holds the absolute
  path). Debug signing is the fallback when `key.properties` is missing. Upload key
  alias `upload`, SHA1 `71:B3:92:79:07:4F:F3:90:76:A1:38:09:0F:5D:3A:C6:75:9C:FF:32`;
  check a bundle with
  `keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab | grep -E "Owner|SHA1"`
  (`keytool` comes from Android Studio's bundled Java, already on `PATH`).
- Manifest on `main`: `POST_NOTIFICATIONS` only (plus the stripped media permissions);
  FileProvider + `mailto`/`SEND` queries for the request form; FCM icon/colour/channel
  meta-data; real AdMob App ID.
- Versions of the live build (Windows, a record only): Flutter 3.41.7, Dart 3.11.5,
  Gradle 8.14, AGP 8.11.1, Kotlin 2.2.20, Java 17 target, minSdk 24 / targetSdk 36
  (Flutter defaults).
- The Mac's tools: Flutter 3.50.1 stable / Dart 3.14.0 (FVM's global default, so
  plain `flutter` works; the project pins nothing), Android Studio's bundled Java 25,
  Android SDK in `~/Library/Android/sdk`. `toolchain-upgrade` builds with Gradle 9.5.0,
  AGP 9.3.1, Kotlin 2.4.20, Java 17 target, minSdk 24 / targetSdk 36.

## Files that are not in Git (and why)

| File | Why it matters |
|---|---|
| `secrets.json` | Real AdMob IDs for release builds. Template: `secrets.example.json`. |
| `android/key.properties` + the `.jks` | Play upload signing. Losing the keystore means no more updates. |
| `android/app/google-services.json` | Firebase config. |
| `symbols/` | Crashlytics de-obfuscation symbols of the **live** release. Every release build overwrites it (`build-release-aab.sh` writes there), so back it up before building, and send test builds' `--split-debug-info` elsewhere. A read-only copy of the live 1.0.0+1 symbols sits in `symbols/live_1.0.0+1/`. |
| `pubspec.lock` | Ignored on `main`; tracked on `notifications`. |

## Commands

Run from the project folder on the Mac, on `toolchain-upgrade` (or `main` once it is
merged). The `.ps1` scripts are the Windows twins; on the Mac use the `.sh` ones.

```
flutter pub get
flutter analyze            # 0 errors/warnings; infos: prefer_const_constructors in counter_screen.dart + 21 material.dart deprecations from Flutter 3.50
flutter run --dart-define-from-file=secrets.json     # or scripts/run-dev.sh
flutter build apk --debug --dart-define-from-file=secrets.json
scripts/build-release-aab.sh                        # obfuscated AAB for Play, writes symbols/
dart run flutter_launcher_icons                     # after changing assets/app_logo.png
```

Check build (no Play upload): keep `symbols/` safe by sending symbols to a scratch folder:
`flutter build appbundle --release --dart-define-from-file=secrets.json --obfuscate --split-debug-info=<scratch folder>`,
then the `keytool` check above, then delete the test bundle.

## Known gaps

- On `toolchain-upgrade`, Flutter warns that the app and 9 plugins still apply the
  separate Kotlin Gradle plugin; it builds today, but a later Flutter will refuse it.
  Migrate the app to built-in Kotlin as its own task; plugins fix themselves as they
  update.
- `README.md` is still the template's README ("App Template v2", bootstrap steps,
  four languages, a "Pre-launch checklist" that `CLAUDE.md` no longer has); only its
  commands were updated for the Mac.
- `ReviewService.recordShare()` is never called (rate prompt never shows).
- Daily reminder never scheduled on `main` (fixed on `notifications`).
- `as` strings exist but the language isn't selectable.
- `privacy/PRIVACY_POLICY.md` still has template placeholders; `privacy_policy.html`
  is the real policy.
- `pixabay_api_key` / `ApiConfig.pixabayApiKey` are unused leftovers.
- No tests exist yet.

## 🎨 Design system (read before building any screen)

**Bright, warm, devotional** — a saffron → temple-gold palette on a warm cream
background, editorial section headers, soft brand-tinted shadows, generous rounding,
press-scale on every tap, smooth crossfades. Nothing pops in abruptly. The audience
includes older, first-time smartphone users in India.

### Colour usage

| Use case | Token |
|---|---|
| AppBar background | `AppColors.background` (cream `#FFF8EC`) — not primary |
| AppBar title + icons, primary buttons | `AppColors.primary` (saffron `#E85A1A`) |
| Body text | `AppColors.textDark` (`#3A1A0A`, manuscript-ink brown) |
| Muted / caption | `AppColors.textMuted` |
| Featured / lit beads | `AppColors.accent` (temple gold) |
| Warnings | `AppColors.warning` |
| Card shadows | `AppSpec.brandShadow` / `heroShadow` (brand-tinted, never gray) |
| Photo scrims | `AppGradients.brandedScrim` / `brandedScrimSoft` |
| List/tile gradients | `AppGradients.palette[i % length]` (6 warm pairs) |

### Typography

| Use | Size / weight |
|---|---|
| AppBar title | 20, w700, Poppins |
| Section title | 22, w700 |
| Card title on photo | 20, w800, white + `AppSpec.textOnPhotoShadow` |
| Body | 14–15, w400–500 |
| Pills / chips / eyebrows | 11–13, w600–700 |

Always set `fontFamilyFallback: ['NotoSans']` on text that may hold Indic glyphs.

### Building blocks (`lib/widgets/`)

`SectionHeader` / `SectionHeader.bar`, `PillBadge` / `PillBadge.translucent`,
`PressScale`, `ProgressiveImage`, `Loader`, `MarqueeText`, `ShlokaPicker`,
`showFeedbackDialogIfReady`. Use these before raw widgets.

### Rules

- Radii: pills 99, cards 20, surfaces 16, inputs 12. Nothing under 12.
- Animations ≤ 450 ms (press-scale 120 ms, list entrance 420 ms, crossfade 450 ms).
- Tap targets ≥ 60 dp (`AppSpec.minTapTarget`); icon + text labels on action buttons.
- Remote images only through `ProgressiveImage`; text on photos only over a scrim or
  with a shadow.
- No `Color(0x…)` literals in screens: add tokens to `lib/utils/constants.dart` first.
- `SafeArea` on every screen with a bottom banner ad.
- Confirmation snackbars after actions; confirm dialogs before resets.
