import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences that survive restarts. Loaded once at boot.
///
/// `hideAds` is free for now; when it becomes a purchase, gate
/// [setHideAds] behind the billing flow — the read side stays as-is.
class SettingsService {
  static const _kVibration = 'set_vibration';
  static const _kVibrationStrength = 'set_vibration_strength';
  static const _kHideAds = 'set_hide_ads';
  static const _kResetDailyMala = 'set_reset_daily_mala';
  static const _kCompletionSound = 'set_completion_sound';
  static const _kCompletionSoundVolume = 'set_completion_sound_volume';
  static const _kDailyReminder = 'set_daily_reminder';

  /// Bell volume 10-100 (percent). Default = slider midpoint-ish.
  static const int defaultCompletionSoundVolume = 90;

  /// Vibration strength 30-255. Drives amplitude AND pulse duration —
  /// many budget vibrators ignore amplitude, but duration is felt
  /// everywhere. Default = slider midpoint.
  static const int defaultVibrationStrength = 140;

  static final ValueNotifier<bool> vibration = ValueNotifier(true);
  static final ValueNotifier<int> vibrationStrength =
      ValueNotifier(defaultVibrationStrength);
  static final ValueNotifier<bool> hideAds = ValueNotifier(false);

  /// When true (default), an in-progress mala count resets to 0 the
  /// first time it's read on a new calendar day — see [JapaStore].
  static final ValueNotifier<bool> resetDailyMala = ValueNotifier(true);

  /// Whether the bell plays when a mala hits 108. Default on.
  static final ValueNotifier<bool> completionSound = ValueNotifier(true);
  static final ValueNotifier<int> completionSoundVolume =
      ValueNotifier(defaultCompletionSoundVolume);

  /// The 7 AM devotional reminder — a separate opt-in from the generic
  /// notification-permission ask, so declining it doesn't also mean
  /// declining announcements or the usage nudge. Default off: it's only
  /// ever turned on by an explicit tap on this toggle, never implied by
  /// answering the permission dialog.
  static final ValueNotifier<bool> dailyReminder = ValueNotifier(false);

  static SharedPreferences? _prefs;

  static Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    vibration.value = _prefs!.getBool(_kVibration) ?? true;
    vibrationStrength.value =
        _prefs!.getInt(_kVibrationStrength) ?? defaultVibrationStrength;
    hideAds.value = _prefs!.getBool(_kHideAds) ?? false;
    resetDailyMala.value = _prefs!.getBool(_kResetDailyMala) ?? true;
    completionSound.value = _prefs!.getBool(_kCompletionSound) ?? true;
    completionSoundVolume.value = _prefs!.getInt(_kCompletionSoundVolume) ??
        defaultCompletionSoundVolume;
    dailyReminder.value = _prefs!.getBool(_kDailyReminder) ?? false;
  }

  static Future<void> setVibrationStrength(int amplitude) async {
    vibrationStrength.value = amplitude.clamp(1, 255);
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_kVibrationStrength, vibrationStrength.value);
  }

  static Future<void> setVibration(bool on) async {
    vibration.value = on;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kVibration, on);
  }

  static Future<void> setHideAds(bool on) async {
    hideAds.value = on;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kHideAds, on);
  }

  static Future<void> setResetDailyMala(bool on) async {
    resetDailyMala.value = on;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kResetDailyMala, on);
  }

  static Future<void> setCompletionSound(bool on) async {
    completionSound.value = on;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kCompletionSound, on);
  }

  static Future<void> setCompletionSoundVolume(int percent) async {
    completionSoundVolume.value = percent.clamp(10, 100);
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setInt(_kCompletionSoundVolume, completionSoundVolume.value);
  }

  static Future<void> setDailyReminder(bool on) async {
    dailyReminder.value = on;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kDailyReminder, on);
  }
}
