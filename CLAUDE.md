# CLAUDE.md

This file primes future Claude Code sessions on what's already wired in
this template so they can focus on app-specific features instead of
re-building platform foundations.

## Origin

This is a **template** extracted from `shayari/` — a published
multilingual shayari/quotes app. Everything app-specific (categories,
content schema, image-search service, canvas editor) was stripped.
What remains is the **reusable platform shell** common to most
consumer mobile apps targeting India.

**This is a starting point, not a finished app.** When you spawn into
a project derived from this template, your job is to build the
features inside `lib/screens/home_screen.dart` and onward — the
plumbing is already done.

## Hard rules for Claude

1. **Don't rebuild what's listed under "What's already built".** It
   works in production. Read first, extend only when needed.
2. **Don't add screens above HomeScreen in the route stack.** Splash →
   MaintenanceGate → HomeScreen is the canonical boot path.
3. **Every screen pushed via Navigator.push MUST wrap its build in
   `ValueListenableBuilder<String>(valueListenable: LocaleService.locale, ...)`**
   or it won't react to language changes. Pushed routes do NOT inherit
   locale rebuilds from MaterialApp. See "Multi-language" below.
4. **Don't add `READ_MEDIA_*` permissions to AndroidManifest.xml.**
   The template intentionally strips them via `tools:node="remove"`
   to pass Play's "Photo and Video Permissions" policy. If you need
   gallery access, use the Android Photo Picker (`image_picker`
   automatically uses it when those permissions are NOT declared).
5. **Never bake real API keys / passwords into source.** Use
   `--dart-define-from-file=secrets.json` (gitignored) + the
   `ApiConfig` pattern in `lib/utils/constants.dart`. For values that
   should be remotely rotatable, also wire them through
   `RemoteConfigService`.
6. **All user-visible strings go through `tr('key')`** from
   `lib/l10n/app_strings.dart`. Never hardcode user-facing text — the
   template ships with 4 languages and the next dev (or you, six
   months later) will not remember which strings are localised.
7. **Comments explain WHY, never WHAT.** The template's existing
   comments document hard-won decisions ("test devices BEFORE
   initialize", "1h cache is the sweet spot", etc.). Match that
   register if you add new ones. Don't restate the code.

## What's already built

### Crash + analytics

`lib/services/analytics_service.dart` → `AppLog` facade:

- `AppLog.init()` boots Firebase Core + wires Crashlytics handlers
  (Flutter framework errors, async / platform errors). Guarded on
  iOS-only and desktop targets so a missing config never crashes
  startup.
- `AppLog.event(name, params)` → Analytics event + Crashlytics
  breadcrumb.
- `AppLog.setKey(k, v)` / `AppLog.screen(name)` → Crashlytics
  searchable custom keys + Analytics screen views.
- `AppLog.error(e, stack, reason)` → non-fatal `recordError`.
- `debugPrint` calls are guarded by `kDebugMode` so release builds
  are silent (R8 tree-shakes the branch entirely).

### Remote Config

`lib/services/remote_config_service.dart`. Pulls live flags from
Firebase Remote Config; exposes them as `ValueNotifier`s so the UI
rebuilds when ops flip a flag in the Firebase console (no restart
needed).

- Defaults: `maintenance_mode=false`, `maintenance_message="..."`,
  `force_update=false`.
- `RemoteConfigService.refresh()` for the "Try again" button on the
  maintenance screen — bypasses the 1 h cache.
- **To add a per-project flag:** see the commented example block at
  the bottom of the service file.

### Maintenance gate + screen

`lib/screens/maintenance_screen.dart` includes both:

- `MaintenanceGate` — a `ValueListenableBuilder` wrapper that swaps any
  child for `MaintenanceScreen` when
  `RemoteConfigService.maintenanceMode` is true. Live takeover.
- `MaintenanceScreen` — full-screen friendly takeover with a "Try
  Again" button that re-fetches Remote Config.

The splash navigates to `MaintenanceGate(child: HomeScreen())` so the
gate sits over the home automatically.

### In-app update

`lib/services/update_service.dart` wraps Google Play's in-app update
flow. Android-only, no-ops gracefully on iOS / sideloaded.

- `RemoteConfigService.forceUpdate=true` → IMMEDIATE update (blocking).
  Otherwise FLEXIBLE (background download + restart prompt).
- Called from `HomeScreen.initState` post-frame.

### Rate the app

`lib/services/review_service.dart` + `lib/widgets/feedback_dialog.dart`.

- `ReviewService.recordShare()` (or whichever action you treat as a
  "happy moment") bumps a counter in SharedPreferences. After
  `_minShares=3` successful events, the home screen calls
  `showFeedbackDialogIfReady(ctx)` which pops the "Loving the app?"
  dialog → tapping Rate calls `InAppReview.requestReview()` → falls
  back to `openStoreListing()` if the native dialog isn't available.
- "Already asked" persists so we never re-prompt (Google guidance:
  don't pester).
- **Hook `ReviewService.recordShare()` at YOUR app's happy moment**
  (share, save, win, level-complete — whatever). The template doesn't
  call it yet.

### Ads

`lib/services/ad_service.dart`:

- `AdConfig.bannerId` / `interstitialId` injected via
  `--dart-define-from-file=secrets.json`. When absent (dev), fall
  back to Google's official **test** ad units — never serves real
  ads in dev.
- `AdConfig.testDeviceIds = [...]` — devices that always see test ads
  even with real ad unit IDs. **CRITICAL**: add every developer/QA
  device here. Tapping real ads from a non-test device flags the
  AdMob account.
- `BannerAdWidget` — zero-height until loaded; pinned at bottom of
  home in the template stub.
- `InterstitialAdService.instance` — frequency-capped singleton
  (every 2nd qualifying action + 60 s cooldown), preloads the next
  ad after each show. Call
  `InterstitialAdService.instance.maybeShow(onDone: () {})` at
  monetisable moments (save, share, level-complete).

### Notifications

Two layers:

1. `lib/services/notification_service.dart` — local notifications
   (flutter_local_notifications):
   - `init()` registers the daily channel + tap handler.
   - `scheduleDailyMorning(hour, minute)` for the daily reminder
     (default 7 AM).
   - `requestPermission()` triggers the Android 13+ runtime prompt.
   - `hasBeenPrompted` / `markPrompted()` — persisted "already asked"
     flag so we don't re-show the opt-in dialog.
   - `show(...)` helper used by FCM foreground rendering.
   - Notification small icon: `@drawable/ic_notification` — a
     monochrome mala-bead ring (matches the app's counting motif).
   - Channel IDs: `daily_morning` (reminder), `fcm_foreground` (FCM).
   - Mala-complete bell: `SoundService` (`lib/services/sound_service.dart`)
     plays `assets/sounds/mala_complete.mp3` on the 108th bead — **drop
     that file in** (any short MP3/AAC/WAV) before launching; every call
     is wrapped so a missing file never crashes the app, it just stays
     silent.

2. `lib/services/messaging_service.dart` — Firebase Cloud Messaging:
   - Subscribes every install to topic `all_users` for "send to all"
     broadcasts from the Firebase console.
   - Foreground messages re-render via local notifications (Android
     hides foreground FCM by default).
   - Background handler is a top-level `vm:entry-point` function (FCM
     requirement) — no-op since Android auto-renders.
   - Tap handlers log `notif_tap_fcm` / `notif_tap_fcm_initial`
     events.

### Multi-language (4 languages baked in)

- `lib/services/locale_service.dart` — `LocaleService.locale`
  (`ValueNotifier<String>`), persisted via SharedPreferences.
  Default: **Hindi (`hi`)**. Supported: `hi`, `en`, `gu`, `as`.
- `tr('key')` from `lib/l10n/app_strings.dart` resolves to the
  current locale, falls back to English, falls back to the key.
- `main.dart` wraps `MaterialApp` in `ValueListenableBuilder<String>`
  so changing language rebuilds the whole top-level tree.

**🚨 Critical pattern for screens pushed via Navigator.push:**

The MaterialApp-level wrapper does NOT propagate rebuilds to routes
already on the navigator stack. So **every screen with translated
content must wrap its `build()` like this:**

```dart
@override
Widget build(BuildContext context) {
  return ValueListenableBuilder<String>(
    valueListenable: LocaleService.locale,
    builder: (context, lang, _) => Scaffold(
      appBar: AppBar(title: Text(tr('app_name'))),
      body: ...,
    ),
  );
}
```

Without this, the user picks a new language → AppBar updates on home
→ user navigates back into a child screen → child still shows the old
language. The stub `HomeScreen` shows the correct pattern.

Fonts: Poppins bundled for UI chrome, NotoSans bundled as the
`fontFamilyFallback` so Devanagari/Gujarati/Bengali/etc render
offline even when the active font lacks those glyphs.

To add a new language: see README.md.

### Share the app

`lib/services/share_app_service.dart` — `ShareAppService.shareLink()`
uses `share_plus` with localised text + Play Store link. Change
`_packageName` to your real Android package name before publishing.

### Splash

`lib/screens/splash_screen.dart` — animated splash, ~1.4 s. Fades +
scales the app logo, then `pushReplacement`s to
`MaintenanceGate(HomeScreen)`. Shows app version (from
`package_info_plus`) at the bottom so QA can confirm builds.

- Logo loaded from `assets/app_logo.png`. **Replace this file** with
  your brand's logo (square, 1024×1024, transparent background fine).
- Wordmark literal `'App Template'` in the Text widget — **rename
  per project**.

### Home (stub)

`lib/screens/home_screen.dart` is deliberately bare and shows
"Replace this with your app screens" copy.

- `initState` post-frame already wires `UpdateService.checkAndPrompt()`
  and `showFeedbackDialogIfReady`.
- `_maybeAskNotify()` is included but commented out — uncomment if
  your app benefits from a daily local reminder.
- AppBar has a 4-language picker + share-app icon.
- `BannerAdWidget` is in `bottomNavigationBar`.
- **Replace the placeholder body** with your app's UI.

### Global loader

`lib/widgets/global_loader.dart` — `Loader.show(message:)`,
`Loader.hide()`, `Loader.wrap(action, message:)`. App-wide blocking
overlay with spinner + optional message. Backed by `OverlayEntry`
inserted into the root Navigator's overlay so it floats above every
route, including dialogs. **Wrapped in `Material(transparency)`** so
Text inside doesn't render with the debug yellow underlines (the
classic "no Material ancestor" Flutter warning).

Wire-up: `main.dart` passes `Loader.navigatorKey` to
`MaterialApp(navigatorKey:)`. Call from anywhere — no context needed.

### Progressive image loader

`lib/widgets/progressive_image.dart` — Instagram-style 3-layer image
loader for any remote URL:

1. Branded gradient floor (instant — box never goes black).
2. Blurred small preview (fades in within 200 ms).
3. Sharp full-res image (crossfades in within 450 ms).

Both URLs are byte-cached on disk by `cached_network_image`. Pair
this with any image API that returns small + large URLs (Pixabay,
Unsplash, your own CDN with thumbnails). If you only have one URL,
pass it as `largeUrl` and the blur stage skips silently.

### Android scaffolding

- **package**: `com.parismitaglobalsolutions.template_app` — rename
  everywhere before publishing (see README "Renaming the app").
- `android/app/build.gradle.kts` wired for:
  - Firebase Crashlytics + Google Services Gradle plugins.
  - Release signing via `android/key.properties` (git-ignored),
    debug fallback when absent.
  - R8 minify + resource shrink in release.
  - `proguard-rules.pro` carries keep rules for Flutter, Firebase,
    AdMob, Play Core (in_app_update / in_app_review), local
    notifications, share_plus, permission_handler, Kotlin coroutines.
- `AndroidManifest.xml`:
  - `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`,
    `READ_MEDIA_VISUAL_USER_SELECTED`, `READ_EXTERNAL_STORAGE` all
    stripped via `tools:node="remove"`. **DO NOT add them back** —
    this is what passes Google Play's "Photo and Video Permissions"
    policy. If your app needs gallery access, use Photo Picker
    (`image_picker` auto-selects it when permissions aren't
    declared).
  - `WRITE_EXTERNAL_STORAGE` capped at SDK 28 (Play-Store-policy
    friendly; used for legacy gallery writes if you add `gal`).
  - `POST_NOTIFICATIONS` for Android 13+ runtime grant.
  - Camera as optional `uses-feature`.
  - AdMob app ID meta-data — **replace test ID with real one**
    before publishing.
  - FCM default_notification_icon + color + channel meta-data wired.
- `android/key.properties.template` shows the four values to fill in;
  copy → `android/key.properties` and edit.

### Scripts

- `scripts/run-dev.ps1` — debug run with
  `--dart-define-from-file=secrets.json`.
- `scripts/build-release.ps1` — obfuscated release **APK** (for
  sideload smoke-tests).
- `scripts/build-release-aab.ps1` — obfuscated release **AAB** (for
  Play Console upload).
- Scripts use ASCII output (no Unicode arrows / em-dashes) because
  Windows PowerShell parses those poorly when files aren't UTF-8
  BOM-encoded.

### Privacy policy

`privacy/privacy_policy.html` + `privacy/PRIVACY_POLICY.md` — styled
HTML ready to host on GitHub Pages or any web host. Find-and-replace
these placeholders:

- `{{APP_NAME}}` — e.g. `Shayari`
- `{{PACKAGE_NAME}}` — e.g. `com.parismitaglobalsolutions.shayari`
- `{{DEVELOPER_NAME}}` — your company name
- `{{CONTACT_EMAIL}}` — support email
- `{{EFFECTIVE_DATE}}` — today's date
- `{{THIRD_PARTY_API}}` — only if you use one beyond Firebase + AdMob

Same URL goes into Play Console → App content → Privacy policy.

## 🎨 Design system & UI/UX (READ BEFORE BUILDING ANY SCREEN)

The template ships with a **specific visual language** that has been
shipped, tested, and refined. New screens MUST follow it — defaulting
to plain Material 3 breaks the brand promise and makes the app feel
generic.

### Design philosophy

**Bright, warm, "happy"** — lavender/plum/peach/gold palette, not the
dark/glassy/blue tech aesthetic. Targets readers who want pleasant
escapism, not productivity tools.

**Editorial / magazine-style** — section headers, kicker bars,
chapter numbers, decorative typography. The reader should feel they
are paging through a beautifully laid-out book.

**Soft & tactile** — generous border-radius, brand-tinted shadows
(never gray), press-scale on every tap, smooth crossfades. Nothing
ever pops in abruptly.

**Layered cards** — every meaningful surface is built in layers:
photo / gradient / scrim / decorative ornament / content. This is
what reads as "modern" without being trendy.

### Colour usage rules

| Use case | Token |
|---|---|
| AppBar background | `AppColors.background` (light) — NOT primary |
| AppBar title + icons | `AppColors.primary` |
| Primary buttons | `AppColors.primary` bg, white text |
| Body text (light bg) | `AppColors.textDark` (#2E2E3A — softer than black) |
| Muted / caption | `AppColors.textMuted` |
| Text on photos | `AppColors.textOnPhoto` + `AppSpec.textOnPhotoShadow` |
| Pills / count badges | `AppColors.primary` on white-92%-alpha |
| Card shadows | `AppSpec.brandShadow` (brand-tinted, NOT gray) |
| Photo scrims | `AppGradients.brandedScrim` (transparent → tinted → black) |
| List-tile gradients | `AppGradients.palette[index % length]` (cycles 6) |
| Featured / premium | `AppColors.accent` (gold) |

### Typography scale

| Use | Size / weight / family |
|---|---|
| Splash wordmark | 28, w700, Poppins, letterSpacing 0.5 |
| AppBar title | 20, w700, Poppins, letterSpacing 0.2 |
| Section title | 22, w700, Poppins |
| Card title | 20, w800, white-on-photo with shadow |
| Card body | 16-16.5, w600, height 1.45-1.55 |
| Pill / chip | 11-12, w700, Poppins |
| Eyebrow / kicker | 11-13, w600-700, letterSpacing 1.2-2.2 (all-caps) |
| Body text | 14-15, w400-500 |
| Caption / muted | 12-13, textMuted |

**Always set `fontFamilyFallback: const ['NotoSans']`** on any text
that might receive Devanagari / Gujarati / Bengali glyphs.

### Reusable building blocks

The template provides these widgets in `lib/widgets/`:

| Widget | Purpose |
|---|---|
| `SectionHeader` | Plain editorial heading (title + subtitle) |
| `SectionHeader.bar` | With a 4 dp coloured rule on the left + kicker text |
| `PillBadge('text')` | Light pill — white bg, primary text |
| `PillBadge.translucent('#01')` | Semi-transparent + hairline border (for photos) |
| `PressScale(onTap, child)` | Tactile tap feedback wrapper |
| `ProgressiveImage(largeUrl, previewUrl)` | Instagram-style blur→sharp loader |
| `Loader.show/hide/wrap` | App-wide blocking spinner |

**Use these before reaching for raw widgets.** They encode the brand
defaults so you don't have to think about radii, shadows, durations.

### Component recipes

#### Photo card with content overlay (home category card pattern)

```dart
PressScale(
  onTap: () => Navigator.push(...),
  child: Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppSpec.cardRadius),
      boxShadow: AppSpec.brandShadow,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppSpec.cardRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ProgressiveImage(largeUrl: photo.large, previewUrl: photo.preview),
          // Branded scrim so text is readable
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: AppGradients.brandedScrim,
                stops: const [0.3, 0.65, 1],
              ),
            ),
          ),
          // Decorative giant " glyph (optional — gives editorial feel)
          const Positioned(left: 10, top: 6, child: Text('"',
            style: TextStyle(fontSize: 64, height: 1,
              color: Color(0x55FFFFFF), fontWeight: FontWeight.w900))),
          // Pill in top-right
          Positioned(top: 10, right: 10, child: PillBadge('${count}')),
          // Title in bottom-left
          Positioned(
            left: 14, right: 14, bottom: 14,
            child: Text(name,
              style: const TextStyle(
                color: Colors.white, fontSize: 20,
                fontWeight: FontWeight.w800,
                shadows: AppSpec.textOnPhotoShadow,
                fontFamilyFallback: ['NotoSans'],
              )),
          ),
        ],
      ),
    ),
  ),
)
```

#### Gradient list tile (no photo, varied per index)

```dart
final pal = AppGradients.palette[i % AppGradients.palette.length];
PressScale(
  onTap: ...,
  child: Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppSpec.cardRadius),
      gradient: LinearGradient(colors: pal,
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      boxShadow: [BoxShadow(
        color: pal[0].withValues(alpha: 0.25),
        blurRadius: 16, offset: const Offset(0, 8))],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppSpec.cardRadius),
      child: Stack(children: [
        // Decorative " " corner ornaments
        const Positioned(left: 8, top: -10, child: Text('"', style: TextStyle(
          fontSize: 90, color: Color(0x33FFFFFF), fontWeight: FontWeight.w900))),
        // Chapter ribbon in top-right
        Positioned(top: 12, right: 12, child: PillBadge.translucent(
          '#${(i + 1).toString().padLeft(2, '0')}')),
        // Centered content + footer cue
        Padding(padding: const EdgeInsets.fromLTRB(22, 36, 22, 48),
          child: Center(child: Text(content, ...))),
      ]),
    ),
  ),
)
```

#### Editorial section header

```dart
SectionHeader(
  title: tr('home_title'),       // e.g. "Choose a mood"
  subtitle: tr('home_subtitle'), // "A few words for every feeling."
)

// or with the kicker bar:
SectionHeader.bar(
  title: '${items.length} items',
  subtitle: tr('tap_hint'),
)
```

### Animation specs

| Interaction | Duration / curve |
|---|---|
| Press-scale (button tap) | 120 ms, easeOut, scale 0.97 |
| List entrance (fade + slide-up) | 420 ms, easeOut, offset 0.12 |
| Stagger between list items | 70 ms × index (first 6 only) |
| Image crossfade (preview → sharp) | 450 ms |
| Image preview fade-in | 200 ms |
| Loader scrim appearance | instant (no transition) |

**Don't animate longer than 450 ms.** Beyond that it feels slow.

### Layout & spacing

- Outer screen padding: **12-20 dp** depending on density.
- Card padding inside: **14-22 dp**.
- Gap between cards in a list: **12-14 dp**.
- Gap between cards in a grid: **12 dp**.
- Section header → first item gap: **8 dp** (with bar) / **16 dp**
  (without bar).
- Bottom safe area: **always** when there's a banner ad — use
  `SafeArea(top: false, child: BannerAdWidget())`.
- Grid aspect ratio for photo cards: **0.78** (taller than wide;
  feels editorial, gives photos breathing room).

### Image treatment

- **Always** use `ProgressiveImage` for remote images. Never raw
  `Image.network` or `CachedNetworkImage` without a placeholder.
- Pair the photo with a **branded scrim** (`AppGradients.brandedScrim`)
  before placing text on top — never put white text directly on a
  photo without a scrim or shadow.
- For text overlaid on photos, always include
  `shadows: AppSpec.textOnPhotoShadow` so it reads on bright spots.

### What NOT to do

- ❌ Don't use Material 3's default `colorScheme` colours blindly —
  the theme overrides AppBar and Buttons; for everything else use
  `AppColors.*` tokens directly.
- ❌ Don't use gray shadows. Use `AppSpec.brandShadow` /
  `AppSpec.heroShadow` (brand-tinted).
- ❌ Don't use 8 dp or smaller radii. Minimum is 12 (inputs / chips);
  prefer 16-20.
- ❌ Don't render `Image.network()` raw. Use `ProgressiveImage`.
- ❌ Don't make ANY interactive surface tap-flat. Wrap in
  `PressScale`.
- ❌ Don't show abrupt state changes. Use `AnimatedSwitcher`,
  `crossFade`, or staggered entrance.
- ❌ Don't hardcode `Color(0x...)` literals in screens. Add them to
  `AppColors` / `AppGradients` first.

## Senior-friendly UI patterns (reference)

The template targets the Indian consumer market where older first-time
smartphone users are common. Patterns that proved out in Shayari:

- **Icon + text labels on action buttons** — bare icons confuse older
  users. The Shayari edit toolbar pairs every icon with a small text
  label (`Change BG`, `Reset position`, etc.).
- **Minimum 72×60 dp tap targets** (`AppSpec.comfortableTapTarget`)
  — exceeds Android's 48 dp recommendation. Easier for shaky hands.
- **Horizontally scrollable rows** for any toolbar — guarantees no
  bottom overflow on small or short screens.
- **SafeArea on every screen** that has a bottom ad banner.
- **Sliders with explicit affordances** — pair a font-size slider
  with `A — A` markers (small to big) so the function is obvious.
- **Confirmation toasts after destructive actions** — "Saved to
  gallery" / "Could not save". Use `ScaffoldMessenger` snackbars.

## What's intentionally NOT here

These came from Shayari but were excluded because they're
content-specific:

- Categories, shayaris, content JSON, multilingual content schema.
- Pixabay service (image search by query).
- Viewer screen (canvas + edit toolbar + color picker).
- Per-category content files & merge script.
- Image picker, gal (gallery save), path_provider,
  flutter_colorpicker dependencies.

If your new app needs any of these, copy them deliberately from the
Shayari repo and adapt — don't drag the whole feature in.

## First steps in a new session

1. **Pick a real app name + package** (see README "Renaming the app").
2. **Replace the brand assets** (logo, notification icon, colours).
3. **Set up Firebase** — new project, drop in `google-services.json`,
   enable Analytics/Crashlytics/Remote Config/FCM.
4. **Set up AdMob** — new app + 1 banner + 1 interstitial, paste IDs
   into `secrets.json`, replace App ID in `AndroidManifest.xml`.
5. **Set up release signing** — generate keystore, fill
   `key.properties`.
6. **Run `flutter pub get`** then `dart run flutter_launcher_icons` to
   regenerate launcher icons from your new logo.
7. **Run `./scripts/run-dev.ps1`** — should boot to a working stub
   home screen.
8. **Build your features** inside `lib/screens/home_screen.dart` and
   sibling files. Wrap each new screen's `build()` in the
   `ValueListenableBuilder<String>` locale pattern (see above).

## Pre-launch checklist (condensed — full version in README)

1. Keystore generated + backed up to USB + cloud + `key.properties`
   filled.
2. Real Firebase project + `google-services.json` in `android/app/`.
3. Real AdMob IDs in `secrets.json` + Manifest App ID updated.
4. Privacy policy hosted at a public URL with placeholders replaced.
5. 5 phone screenshots ready (home + 3-4 feature screens).
6. Short + long descriptions written in each target language.
7. `./scripts/build-release-aab.ps1` produces a clean AAB.
8. Tested the release AAB on a real device (not just debug).
9. Crashlytics dashboard enabled, test crash verified before
   removing the test code.
10. Internal testing track up + 3+ days of friend testing.

## Commands

```
flutter pub get
flutter analyze
flutter run --dart-define-from-file=secrets.json   # or ./scripts/run-dev.ps1
./scripts/build-release-aab.ps1                    # for Play Console
dart run flutter_launcher_icons                    # after changing assets/app_logo.png
```

## Dependencies (note)

`firebase_core` + `firebase_crashlytics` + `firebase_analytics` +
`firebase_remote_config` + `firebase_messaging` (Firebase stack),
`google_mobile_ads` (AdMob), `in_app_update` + `in_app_review` (Play
Core), `flutter_local_notifications` + `timezone`, `share_plus`,
`url_launcher`, `shared_preferences`, `permission_handler`, `http`,
`package_info_plus`, `cached_network_image`.

## Style notes

- Translations: every UI string goes through `tr('key')` from
  `lib/l10n/app_strings.dart`. Don't hardcode user-visible text.
- Comments: only the WHY (non-obvious reasons, gotchas). Don't repeat
  what the code says.
- Errors that the user can't act on go to `AppLog.error` with a
  `reason:` and are swallowed — they should never crash the app.
- Default to NO comments unless removing the comment would confuse a
  future reader.
- New screens MUST wrap `build()` in `ValueListenableBuilder<String>`
  on `LocaleService.locale` (see "Multi-language" above).
