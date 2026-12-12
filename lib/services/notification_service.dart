import 'dart:io';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'analytics_service.dart';
import 'announcement_link_handler.dart';

/// Schedules a gentle daily morning notification to bring users back each day —
/// the single biggest driver of daily opens (and therefore ad revenue).
///
/// Uses a repeating local notification at ~7 AM. No server / push infra needed.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static SharedPreferences? _prefs;

  static const _dailyId = 1001;
  static const _channelId = 'daily_morning';
  static const _kPrompted = 'notif_prompted';

  /// Whether we've already shown the one-time opt-in prompt on the home screen.
  static Future<bool> get hasBeenPrompted async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!.getBool(_kPrompted) ?? false;
  }

  static Future<void> markPrompted() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setBool(_kPrompted, true);
  }

  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  static Future<void> init() async {
    if (_ready || !_supported) return;
    tz.initializeTimeZones();

    // Default small icon for local notifications. Must be a monochrome
    // drawable — Android renders the launcher (mipmap) as a grey square in
    // the status bar otherwise.
    const androidInit = AndroidInitializationSettings('@drawable/ic_notification');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings:
          const InitializationSettings(android: androidInit, iOS: iosInit),
      // Tap handler — Android auto-launches the activity on tap (the
      // launcher activity has singleTop launch mode), so we don't need to
      // navigate anywhere from here. We just log the tap so we can see
      // notification → engagement in Analytics.
      onDidReceiveNotificationResponse: (response) {
        AppLog.event('notif_tap_local',
            params: {'payload': response.payload ?? ''});
        final payload = response.payload;
        if (payload != null && payload.startsWith('link:')) {
          openAnnouncementLink(payload.substring('link:'.length));
        }
      },
    );
    _ready = true;
  }

  /// Requests notification permission politely (Android 13+ / iOS). Returns
  /// whether it was granted. Safe to call repeatedly.
  static Future<bool> requestPermission() async {
    if (!_supported) return false;
    await init();
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(
            alert: true, badge: true, sound: true) ??
        false;
  }

  /// Schedule (or reschedule) the daily 7 AM japa reminder.
  static Future<void> scheduleDailyMorning({
    int hour = 7,
    int minute = 0,
    required String title,
    required String body,
  }) async {
    if (!_supported) return;
    await init();

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Daily Japa Reminder',
        channelDescription: 'A gentle daily nudge to complete your japa',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_notification',
        // Brand-tinted accent on the icon + sidebar. Matches AppColors.primary.
        color: Color(0xFFFF7A00),
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: _dailyId,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOf(hour, minute),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  static Future<void> cancelDaily() => _plugin.cancel(id: _dailyId);

  /// Whether this app can currently post notifications at all — false both
  /// when the runtime permission was never granted (or was revoked) AND
  /// when the user switched the app's notifications off by hand in system
  /// settings. Those two look identical to the user and have identical
  /// consequences, so a bare permission check alone would miss the second
  /// case entirely. Android-only: this app's notification features are all
  /// Android-first, and iOS support is unverified elsewhere in the codebase.
  static Future<bool> notificationsAllowed() async {
    if (!Platform.isAndroid) return true;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? true;
  }

  /// Render an immediate system notification. Used by [MessagingService]
  /// to surface FCM messages that arrive while the app is in the
  /// foreground (Android hides those by default).
  static Future<void> show({
    required int id,
    String? title,
    String? body,
    required NotificationDetails details,
    String? payload,
  }) async {
    if (!_supported) return;
    await init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
