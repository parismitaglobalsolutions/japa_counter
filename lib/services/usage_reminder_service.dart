import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import 'analytics_service.dart';
import 'locale_service.dart';
import 'notification_service.dart';

/// A quiet nudge for someone who hasn't opened the app in a couple of days.
///
/// Deliberately modest, and the limits are the point. Re-engagement
/// notifications are the fastest way to earn an uninstall, and an uninstall
/// costs far more than the session it was chasing — so this stops after
/// [_maxReminders] unanswered ones and resets completely the moment the app
/// is opened. Someone using the app never sees one at all.
///
/// Built on `android_alarm_manager_plus` rather than
/// `flutter_local_notifications`' own `zonedSchedule`: zonedSchedule bakes
/// the notification's title/body in at *schedule* time with no way to run
/// code when the alarm actually fires, but the cap check and message
/// rotation both need to happen at fire time. `oneShotAt`'s
/// `rescheduleOnReboot` also gives this reminder boot survival, which
/// zonedSchedule does not — this app's existing daily reminder does not
/// survive a reboot for exactly that reason.
class UsageReminderService {
  UsageReminderService._();

  static const _keySentCount = 'usage_reminder_sent';
  static const _keyMessageIndex = 'usage_reminder_next_index';

  static const _channelId = 'usage_reminder';
  static const _notificationId = 4201;
  static const _alarmId = 4201;

  static const _interval = Duration(days: 2);

  /// After this many unanswered nudges, stop. Someone who ignored three is
  /// not persuadable by a fourth.
  static const _maxReminders = 3;

  /// Rotated so a returning user doesn't see the same sentence every time —
  /// the index keeps advancing across cycles (never resets on open), only
  /// the sent *count* resets, so variety continues even for someone who
  /// gets nudged over several separate idle stretches.
  static const _messageKeys = [
    ('usage_reminder_title_1', 'usage_reminder_body_1'),
    ('usage_reminder_title_2', 'usage_reminder_body_2'),
    ('usage_reminder_title_3', 'usage_reminder_body_3'),
  ];

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  /// Call once at startup, before [onAppOpened]. `android_alarm_manager_plus`
  /// requires this before any scheduling call.
  static Future<void> initialize() async {
    if (!_supported) return;
    try {
      await AndroidAlarmManager.initialize();
    } catch (e, s) {
      AppLog.error(e, s, reason: 'AndroidAlarmManager init failed');
    }
  }

  /// Call whenever the app is opened. Resets the sent count and starts the
  /// idle clock again from now, so the count only ever measures consecutive
  /// *ignored* nudges — someone actively using the app never sees one.
  static Future<void> onAppOpened() async {
    if (!_supported) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keySentCount, 0);
    await _schedule();
  }

  static Future<void> _schedule() async {
    try {
      await AndroidAlarmManager.oneShotAt(
        DateTime.now().add(_interval),
        _alarmId,
        _onReminderDue,
        exact: false,
        wakeup: true,
        rescheduleOnReboot: true,
      );
    } catch (e, s) {
      AppLog.error(e, s, reason: 'usage reminder schedule failed');
    }
  }

  /// Runs when the alarm fires — in a separate headless isolate if the app
  /// was killed, which is why this must be a top-level/static function
  /// rather than an instance method (mirrors the FCM background handler in
  /// messaging_service.dart for the same reason).
  @pragma('vm:entry-point')
  static Future<void> _onReminderDue() async {
    final prefs = await SharedPreferences.getInstance();
    final sent = prefs.getInt(_keySentCount) ?? 0;
    if (sent >= _maxReminders) return;

    // Posting into the void wouldn't reach anyone, and re-arming forever
    // for a permission the user has switched off has no point — the chain
    // simply stops here. Opening the app resets everything via
    // [onAppOpened], including re-arming this.
    if (!await NotificationService.notificationsAllowed()) return;

    final index = (prefs.getInt(_keyMessageIndex) ?? 0) % _messageKeys.length;
    final (titleKey, bodyKey) = _messageKeys[index];
    final lang = await LocaleService.readSaved();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Reminders',
        // Its own channel, separate from Announcements and the daily
        // reminder, so someone who wants those but not this nudge can
        // switch off exactly this one.
        channelDescription: 'Occasional suggestions to try the app again',
        importance: Importance.low,
        priority: Priority.low,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await NotificationService.show(
      id: _notificationId,
      title: _localized(titleKey, lang),
      body: _localized(bodyKey, lang),
      details: details,
    );
    AppLog.event('usage_reminder_shown', params: {'index': index});

    await prefs.setInt(_keySentCount, sent + 1);
    await prefs.setInt(_keyMessageIndex, index + 1);

    if (sent + 1 < _maxReminders) await _schedule();
  }

  static String _localized(String key, String lang) =>
      kStrings[key]?[lang] ?? kStrings[key]?['en'] ?? '';
}
