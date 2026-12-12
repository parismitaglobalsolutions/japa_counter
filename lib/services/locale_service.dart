import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';

/// Lightweight runtime locale service (no codegen).
///
/// **Default = Hindi**, with English / Gujarati available.
/// For India-targeted apps this is almost always the right default.
/// To re-purpose the template for a different region:
///   1. Change [_default] to the relevant ISO code.
///   2. Reorder / replace [supported].
///   3. Update [labelFor] entries.
///   4. Translate every key in `lib/l10n/app_strings.dart`.
///
/// Users can switch language at runtime via the popup in HomeScreen.
/// `tr()` and any widget wrapped in `ValueListenableBuilder<String>(
/// valueListenable: LocaleService.locale, ...)` rebuilds instantly.
class LocaleService {
  static const supported = ['hi', 'en', 'gu'];
  static const _default = 'hi';
  static const _kLang = 'app_lang';

  /// Current language code. Whole-app rebuild on change via main.dart.
  static final ValueNotifier<String> locale = ValueNotifier<String>(_default);

  static SharedPreferences? _prefs;

  static Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final saved = _prefs?.getString(_kLang);
    locale.value =
        (saved != null && supported.contains(saved)) ? saved : _default;
  }

  /// Reads the saved language directly from SharedPreferences, without
  /// touching [locale] — for code that may run in a separate isolate with
  /// no access to this one's in-memory `ValueNotifier` state (e.g. a
  /// background alarm callback).
  static Future<String> readSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kLang);
    return (saved != null && supported.contains(saved)) ? saved : _default;
  }

  static Future<void> setLocale(String code) async {
    if (!supported.contains(code)) return;
    locale.value = code;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(_kLang, code);
  }

  static Locale get materialLocale => Locale(locale.value);

  /// Human-readable label for a language code (used in the picker UI).
  /// Each label is rendered in its OWN script so the picker is
  /// self-explanatory.
  static String labelFor(String code) {
    switch (code) {
      case 'hi':
        return 'हिन्दी';
      case 'gu':
        return 'ગુજરાતી';
      case 'en':
      default:
        return 'English';
    }
  }
}

/// Translate a key for the current locale. Falls back to English, then the
/// key itself if no translation exists.
String tr(String key) {
  final lang = LocaleService.locale.value;
  final entry = kStrings[key];
  if (entry == null) return key;
  return entry[lang] ?? entry['en'] ?? key;
}
