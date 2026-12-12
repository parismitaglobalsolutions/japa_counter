import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/locale_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';

const _kNotificationSettingsChannel = MethodChannel('app.settings/notifications');

Future<void> _openNotificationSettings() async {
  try {
    await _kNotificationSettingsChannel.invokeMethod('openNotificationSettings');
  } catch (_) {
    // Nothing sensible to fall back to here — MainActivity.kt already
    // carries its own direct-then-app-info fallback chain natively.
  }
}

/// Standing notice that notifications are off, with the way to fix it.
///
/// A sibling below the screen's content rather than an overlay on top of
/// it, so it takes its own space and can never cover the last item of a
/// scrolled list.
///
/// Re-checks every time the app resumes to the foreground — granting the
/// permission happens in system settings, a different screen entirely, and
/// nothing else tells this widget it happened.
class NotificationsOffBanner extends StatefulWidget {
  const NotificationsOffBanner({super.key});

  @override
  State<NotificationsOffBanner> createState() =>
      _NotificationsOffBannerState();
}

class _NotificationsOffBannerState extends State<NotificationsOffBanner>
    with WidgetsBindingObserver {
  bool _allowed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final allowed = await NotificationService.notificationsAllowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  @override
  Widget build(BuildContext context) {
    if (_allowed) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppSpec.surfaceRadius),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.notifications_off_rounded,
              size: 20, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('notifications_off_message'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                    fontFamilyFallback: ['NotoSans'],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('notifications_off_action'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                    fontFamilyFallback: ['NotoSans'],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpec.pillRadius),
            elevation: 3,
            shadowColor: AppColors.warning.withValues(alpha: 0.3),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppSpec.pillRadius),
              onTap: _openNotificationSettings,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Text(
                  tr('open_settings'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                    fontFamilyFallback: ['NotoSans'],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
