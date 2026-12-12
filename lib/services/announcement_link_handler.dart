import 'package:url_launcher/url_launcher.dart';

import 'analytics_service.dart';

/// Key in a push message's custom DATA payload (set via Firebase console's
/// "Additional options"), never the notification payload — data survives
/// on both delivery paths (SDK-drawn when backgrounded/killed, app-drawn
/// when foreground), the notification-only payload does not.
const String kAnnouncementLinkKey = 'link';

/// Opens an announcement's link and records the tap. Shared by
/// [MessagingService] (background/killed taps, read straight off the
/// [RemoteMessage]) and [NotificationService] (foreground taps, where the
/// link travels as a local-notification payload) so both paths count the
/// same way — Firebase's own Sent/Opened stats only ever see notifications
/// its SDK drew, so a foreground tap is otherwise invisible to them.
///
/// No-ops (fires nothing) when there's no link: tapping a plain
/// announcement just opens the app, unchanged from before.
Future<void> openAnnouncementLink(String? link) async {
  if (link == null || link.isEmpty) return;
  AppLog.event('announcement_opened', params: {'has_link': true});
  try {
    final ok =
        await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    if (!ok) {
      AppLog.event('announcement_link_failed', params: {'reason': 'no_handler'});
    }
  } catch (e, s) {
    // A device with no browser/handler for the link is rare but real —
    // this must never crash the app the user only wanted to open.
    AppLog.event('announcement_link_failed',
        params: {'reason': e.runtimeType.toString()});
    AppLog.error(e, s, reason: 'announcement link open failed');
  }
}
