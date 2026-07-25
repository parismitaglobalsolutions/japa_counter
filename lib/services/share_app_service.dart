import 'package:share_plus/share_plus.dart';
import 'analytics_service.dart';
import 'locale_service.dart';

/// Shares a friendly invite + Play Store link to a friend. Localised via
/// `tr()` so each user shares in their app language.
///
/// IMPORTANT: replace [_packageName] with your real Android package name
/// before publishing. Until then the link points nowhere useful.
class ShareAppService {
  static const _packageName = 'com.parismitaglobalsolutions.japa_counter';
  static const _playStoreUrl =
      'https://play.google.com/store/apps/details?id=$_packageName';

  static Future<void> shareLink() async {
    AppLog.event(
      'share_app_link',
      params: {'lang': LocaleService.locale.value},
    );
    await Share.share(
      '${tr('share_app_text')}\n\n$_playStoreUrl',
      subject: tr('share_app_subject'),
    );
  }
}
