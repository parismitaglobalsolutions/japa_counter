import 'dart:async';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'analytics_service.dart';

/// Live config from Firebase Remote Config.
///
/// Flags are exposed as `ValueListenable`s so widgets (e.g. the
/// maintenance gate) can rebuild automatically when a remote change
/// lands — no app restart needed.
///
/// Default remote keys (configure in the Firebase console):
///   - maintenance_mode    (bool)   — true → show full-screen takeover
///   - maintenance_message (string) — body text on the maintenance screen
///   - force_update        (bool)   — true → IMMEDIATE update (blocks UI)
///
/// **To add a project-specific flag:**
///   1. Add a static `ValueNotifier<T>` here.
///   2. Add a default value inside `setDefaults({...})`.
///   3. Read it inside `_readAll()`.
///   4. Reference from your screen via `ValueListenableBuilder<T>`.
///
/// Example (commented block at the bottom).
class RemoteConfigService {
  static final ValueNotifier<bool> maintenanceMode = ValueNotifier(false);
  static final ValueNotifier<String> maintenanceMessage =
      ValueNotifier('We are upgrading the app. Please check back shortly.');
  static final ValueNotifier<bool> forceUpdate = ValueNotifier(false);

  /// Override for the bundled Pixabay key — lets ops rotate a burnt key
  /// without shipping a new APK.
  static final ValueNotifier<String> pixabayKey = ValueNotifier('');

  /// JSON array of gods for the home grid:
  ///   [{"key":"god_ganesh","image":"https://…/ganesh.jpg",
  ///     "name":{"en":"Ganesha","hi":"गणेश","gu":"ગણેશ","as":"গণেশ"}}, ...]
  /// `name` is the source of truth for display/search in every language
  /// (missing lang → en → l10n fallback). `image` omitted → gradient
  /// tile. Empty string → the app's baked-in default list of 10 gods.
  static final ValueNotifier<String> godsJson = ValueNotifier('');

  /// Where the god-request form sends mail. Dedicated per-app Gmail,
  /// auto-forwarded + labelled into the main company inbox.
  static final ValueNotifier<String> supportEmail =
      ValueNotifier('japacounter.app@gmail.com');

  static FirebaseRemoteConfig? _rc;

  /// Initialise Remote Config. Safe to call once at startup. Wrapped in
  /// a try/catch so a missing/misconfigured Firebase project never
  /// crashes the app — defaults stay in place and the user sees a
  /// normal home screen.
  static Future<void> init() async {
    try {
      _rc = FirebaseRemoteConfig.instance;
      await _rc!.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        // 1h cache is the sweet spot for ops-style flags (faster than
        // the 12h default but still cheap on quota). Debug builds fetch
        // fresh every launch so console edits show up immediately.
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(hours: 1),
      ));
      await _rc!.setDefaults(<String, dynamic>{
        'maintenance_mode': false,
        'maintenance_message': maintenanceMessage.value,
        'force_update': false,
        'pixabay_api_key': '',
        'gods_json': '',
        'support_email': supportEmail.value,
      });
      await _rc!.fetchAndActivate();
      _readAll();

      // Realtime updates while the app is running — flip a flag from
      // the Firebase console and the running app reflects it within
      // seconds.
      _rc!.onConfigUpdated.listen((_) async {
        try {
          await _rc!.activate();
          _readAll();
        } catch (e, s) {
          AppLog.error(e, s, reason: 'remote_config activate failed');
        }
      });
    } catch (e, s) {
      // Don't propagate — defaults already in place.
      AppLog.error(e, s, reason: 'remote_config init failed');
    }
  }

  static void _readAll() {
    if (_rc == null) return;
    maintenanceMode.value = _rc!.getBool('maintenance_mode');
    final msg = _rc!.getString('maintenance_message');
    if (msg.isNotEmpty) maintenanceMessage.value = msg;
    forceUpdate.value = _rc!.getBool('force_update');
    pixabayKey.value = _rc!.getString('pixabay_api_key');
    godsJson.value = _rc!.getString('gods_json');
    final mail = _rc!.getString('support_email');
    if (mail.isNotEmpty) supportEmail.value = mail;
  }

  /// Force a fresh fetch (e.g. when the user taps "Try again" on the
  /// maintenance screen). Bypasses the 1h cache.
  static Future<void> refresh() async {
    if (_rc == null) return;
    try {
      await _rc!.fetch();
      await _rc!.activate();
      _readAll();
    } catch (_) {/* ignore */}
  }
}

// ── Per-project pattern (uncomment + adapt) ────────────────────────────
//
// Add a getter for any external API key you want to be remotely
// rotatable. Combine with constants.dart's ApiConfig:
//
//   class RemoteConfigService {
//     static final ValueNotifier<String> yourApiKey = ValueNotifier('');
//     // ...
//     static void _readAll() {
//       // ...
//       yourApiKey.value = _rc!.getString('your_api_key');
//     }
//   }
//
//   class ApiConfig {
//     static const String _baked = String.fromEnvironment('YOUR_API_KEY');
//     static String get yourApiKey {
//       final remote = RemoteConfigService.yourApiKey.value;
//       return remote.isNotEmpty ? remote : _baked;
//     }
//   }
