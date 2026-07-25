import 'dart:io';
import 'package:in_app_update/in_app_update.dart';
import 'analytics_service.dart';
import 'remote_config_service.dart';

/// Wraps Google Play's in-app update flow. Android-only — silently no-ops on
/// other platforms so the call site doesn't have to platform-check.
///
/// The Remote Config `force_update` flag chooses between two flows:
///   - true  → IMMEDIATE update (blocking full-screen, user can't dismiss)
///   - false → FLEXIBLE update (background download + restart prompt)
class UpdateService {
  static bool _checkedThisSession = false;

  /// Ask Play Store if a newer version exists, and if so prompt the user with
  /// the native update UI. Safe to call multiple times — only does work once
  /// per app session.
  static Future<void> checkAndPrompt() async {
    if (!Platform.isAndroid) return;
    if (_checkedThisSession) return;
    _checkedThisSession = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }
      AppLog.event('update_available',
          params: {'flexible': info.flexibleUpdateAllowed});

      if (RemoteConfigService.forceUpdate.value &&
          info.immediateUpdateAllowed) {
        AppLog.event('update_immediate_start');
        await InAppUpdate.performImmediateUpdate();
      } else if (info.flexibleUpdateAllowed) {
        AppLog.event('update_flexible_start');
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          await InAppUpdate.completeFlexibleUpdate();
          AppLog.event('update_flexible_complete');
        }
      }
    } catch (e, s) {
      // Common reasons: APK is sideloaded (not from Play Store) or Play
      // services unavailable. Either way — silent no-op is correct.
      AppLog.error(e, s, reason: 'in_app_update check/prompt failed');
    }
  }
}
