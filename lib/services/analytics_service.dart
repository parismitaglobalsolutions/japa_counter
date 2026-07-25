import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

/// One place for crash reporting + event/key logging.
///
/// - `init()` boots Firebase and routes all uncaught Flutter/async errors to
///   Crashlytics. It never throws, so a misconfigured Firebase can't crash the
///   app (e.g. running on a desktop without native config).
/// - `event(name)` logs an Analytics event AND drops a Crashlytics breadcrumb,
///   so a crash report shows the trail of what the user did just before it.
/// - `setKey(k, v)` / `screen(name)` attach searchable context to crash reports
///   ("which screen / language / element was active") — the "easy find the
///   place" part.
/// - `error(e, stack)` records a handled (non-fatal) error with a reason.
class AppLog {
  static bool _ready = false;
  static FirebaseAnalytics? _analytics;

  /// Crashlytics only supports mobile; Analytics works more broadly but we gate
  /// both on a successful Firebase init.
  static bool get _crashSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static FirebaseAnalytics? get analytics => _analytics;

  /// Boot Firebase + wire crash handlers. Call once, early in main().
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _analytics = FirebaseAnalytics.instance;
      _ready = true;

      if (_crashSupported) {
        // Send Flutter framework errors to Crashlytics (keep any existing handler).
        final prior = FlutterError.onError;
        FlutterError.onError = (details) {
          prior?.call(details);
          FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        };
        // Send uncaught async / platform errors to Crashlytics.
        PlatformDispatcher.instance.onError = (error, stack) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
          return true;
        };
      }
    } catch (e, s) {
      _ready = false;
      if (kDebugMode) {
        debugPrint('AppLog: Firebase init failed (logging disabled): $e\n$s');
      }
    }
  }

  /// Log a named event (key) with optional params. Doubles as a Crashlytics
  /// breadcrumb so you can see what led up to a crash.
  static Future<void> event(String name, {Map<String, Object>? params}) async {
    if (kDebugMode) debugPrint('📊 event: $name ${params ?? ''}');
    if (!_ready) return;
    if (_crashSupported) {
      FirebaseCrashlytics.instance.log('event:$name ${params ?? ''}');
    }
    try {
      await _analytics?.logEvent(name: name, parameters: params);
    } catch (_) {/* invalid name / reserved — ignore */}
  }

  /// Attach a searchable key/value to crash reports (and an Analytics user
  /// property). Use for context like current screen or selected language.
  static Future<void> setKey(String key, Object value) async {
    if (kDebugMode) debugPrint('🔑 key: $key = $value');
    if (!_ready) return;
    if (_crashSupported) {
      FirebaseCrashlytics.instance.setCustomKey(key, value);
    }
    try {
      await _analytics?.setUserProperty(name: key, value: value.toString());
    } catch (_) {}
  }

  /// Record a handled (non-fatal) error with optional human-readable reason.
  static Future<void> error(Object error, StackTrace? stack,
      {String? reason}) async {
    if (kDebugMode) debugPrint('🐞 error: $error  reason=$reason');
    if (!_ready || !_crashSupported) return;
    await FirebaseCrashlytics.instance
        .recordError(error, stack, reason: reason);
  }

  /// Mark a screen view: Analytics screen_view + a 'screen' crash key +
  /// breadcrumb. Call from each screen's initState.
  static Future<void> screen(String name) async {
    if (kDebugMode) debugPrint('🖥 screen: $name');
    if (!_ready) return;
    if (_crashSupported) {
      FirebaseCrashlytics.instance.setCustomKey('screen', name);
      FirebaseCrashlytics.instance.log('screen:$name');
    }
    try {
      await _analytics?.logScreenView(screenName: name);
    } catch (_) {}
  }
}
