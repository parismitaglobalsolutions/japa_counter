import 'package:flutter/material.dart';
import '../services/locale_service.dart';
import '../services/review_service.dart';
import '../utils/constants.dart';

/// Friendly "Like our app? Please rate us" prompt.
///
/// Three outcomes:
///   - Rate now    → opens the native Play Store in-app review (no nav away)
///   - Maybe later → just dismisses
///   - "Asked" flag is set in both cases so we never re-prompt this user.
///
/// Don't call this directly — go through [showFeedbackDialogIfReady] so the
/// gating logic stays in one place.
Future<void> showFeedbackDialogIfReady(BuildContext context) async {
  if (!await ReviewService.shouldAsk()) return;
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Text('⭐', style: TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tr('rate_title'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins',
                  fontFamilyFallback: ['NotoSans'],
                )),
          ),
        ],
      ),
      content: Text(
        tr('rate_body'),
        style: const TextStyle(fontSize: 15, height: 1.4),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      actions: [
        TextButton(
          onPressed: () async {
            await ReviewService.markDismissed();
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: Text(tr('rate_later')),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            Navigator.pop(ctx);
            await ReviewService.openRating();
          },
          icon: const Icon(Icons.star, size: 18),
          label: Text(tr('rate_now')),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    ),
  );
}
