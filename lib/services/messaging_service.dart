import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'analytics_service.dart';
import 'announcement_link_handler.dart';
import 'notification_service.dart';

/// FCM background handler. Must be top-level + `vm:entry-point` so Flutter
/// can spin it up in a separate isolate when the app is killed.
/// No-op: the SDK shows the notification automatically; hook here only if
/// we add data-only sends.
@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {}

/// Firebase Cloud Messaging wrapper. Subscribes every install to the
/// `all_users` topic so the Firebase Console "send to all" reaches the
/// fleet without per-user token bookkeeping. Tap-to-open is automatic on
/// Android via the default notification click action.
class MessagingService {
  static bool _ready = false;
  static const _broadcastTopic = 'all_users';
  static const _foregroundChannelId = 'fcm_foreground';

  static Future<void> init() async {
    if (_ready) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      FirebaseMessaging.onBackgroundMessage(_backgroundHandler);
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await FirebaseMessaging.instance.subscribeToTopic(_broadcastTopic);

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        AppLog.setKey('fcm_token_prefix', token.substring(0, 12));
      }

      // Foreground messages don't render automatically on Android — re-emit
      // via flutter_local_notifications so the user sees a status-bar entry.
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        AppLog.event('notif_tap_fcm_initial',
            params: {'id': initial.messageId ?? ''});
        openAnnouncementLink(initial.data[kAnnouncementLinkKey]);
      }
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        AppLog.event('notif_tap_fcm', params: {'id': m.messageId ?? ''});
        openAnnouncementLink(m.data[kAnnouncementLinkKey]);
      });

      _ready = true;
    } catch (e, s) {
      // Common on emulators without Play services — don't crash startup.
      AppLog.error(e, s, reason: 'fcm init failed');
    }
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;
    AppLog.event('notif_received_foreground',
        params: {'id': message.messageId ?? ''});
    final link = message.data[kAnnouncementLinkKey];
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _foregroundChannelId,
        'Japa Counter updates',
        channelDescription:
            'Announcements and new-content alerts from the Japa Counter team',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@drawable/ic_notification',
        color: Color(0xFFFF7A00),
      ),
      iOS: DarwinNotificationDetails(),
    );
    await NotificationService.show(
      // Hash so duplicate sends collapse instead of stacking.
      id: message.hashCode & 0x7fffffff,
      title: n.title,
      body: n.body,
      details: details,
      // Carries the link across to the tap handler in notification_service.dart
      // — a foreground message has no RemoteMessage left to read from once
      // it's just a status-bar entry, so the link has to travel as payload.
      payload: (link != null && link.isNotEmpty) ? 'link:$link' : null,
    );
  }
}
