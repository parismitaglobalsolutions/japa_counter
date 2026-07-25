import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analytics_service.dart';

/// In-app review prompt. Uses Google Play's native review API when available
/// (no app restart, no navigation), and falls back to the Play Store listing
/// otherwise.
///
/// Gating: we only ask after the user has successfully shared at least
/// [_minShares] greetings, never more than once. That respects Google's
/// guidance (don't pester users) and matches the older audience UX —
/// shouldn't feel pushy.
class ReviewService {
  static const _kShareCount = 'review_share_count';
  static const _kReviewAsked = 'review_asked';
  static const _minShares = 3;

  static final _inAppReview = InAppReview.instance;

  /// Bump the share counter — call this whenever a share completes
  /// successfully.
  static Future<void> recordShare() async {
    final prefs = await SharedPreferences.getInstance();
    final n = (prefs.getInt(_kShareCount) ?? 0) + 1;
    await prefs.setInt(_kShareCount, n);
  }

  /// Whether we should show the "rate us?" dialog now.
  static Future<bool> shouldAsk() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kReviewAsked) ?? false) return false;
    final n = prefs.getInt(_kShareCount) ?? 0;
    return n >= _minShares;
  }

  /// Trigger the rating UX and mark "asked" so we don't ever bother the user
  /// again from this code path.
  static Future<void> openRating() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kReviewAsked, true);
    AppLog.event('review_rate_tapped');
    try {
      if (await _inAppReview.isAvailable()) {
        await _inAppReview.requestReview();
      } else {
        await _inAppReview.openStoreListing();
      }
    } catch (e, s) {
      AppLog.error(e, s, reason: 'review_service openRating failed');
    }
  }

  /// User dismissed the prompt. We still mark "asked" so we don't ask again
  /// — re-prompting feels nagging on a daily-use app.
  static Future<void> markDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kReviewAsked, true);
    AppLog.event('review_dismissed');
  }
}
