import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Small fully-rounded count / label chip — a "108" badge, an "OPEN"
/// cue, a chapter number ribbon, a "NEW" tag.
///
/// Two visual styles:
///   - **Light** (default) — white-ish background + brand-saffron text.
///     Sits on top of photos / dark gradients.
///   - **Translucent** — semi-transparent with a hairline border. Sits
///     directly on photos when you want minimal contrast.
///
/// Examples:
///   PillBadge('108')                                   // on photo card
///   PillBadge.translucent('#01')                       // chapter ribbon
///   PillBadge('NEW', color: AppColors.accent)          // featured
class PillBadge extends StatelessWidget {
  final String text;
  final Color? background;
  final Color? foreground;
  final bool translucent;
  final double fontSize;
  final double letterSpacing;

  const PillBadge(
    this.text, {
    super.key,
    Color? color,
    this.fontSize = 12,
    this.letterSpacing = 0,
  })  : background = color != null ? null : Colors.white,
        foreground = color ?? AppColors.primary,
        translucent = false;

  const PillBadge.translucent(
    this.text, {
    super.key,
    this.fontSize = 11,
    this.letterSpacing = 0.6,
  })  : background = null,
        foreground = Colors.white,
        translucent = true;

  @override
  Widget build(BuildContext context) {
    final bg = translucent
        ? Colors.white.withValues(alpha: 0.22)
        : (background ?? Colors.white).withValues(alpha: 0.92);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpec.pillRadius),
        border: translucent
            ? Border.all(color: Colors.white.withValues(alpha: 0.5))
            : null,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: letterSpacing,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }
}
