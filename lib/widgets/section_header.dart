import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Editorial section header — "kicker bar + title + subtitle".
///
/// Used at the top of any content list/grid to introduce the section
/// with intent. Inspired by magazine layouts where a small coloured
/// rule precedes the section name. Example in this app:
///   - Home: "Choose your deity" / "Tap a name to begin japa."
///
/// Example:
///   SectionHeader(
///     title: tr('home_title'),
///     subtitle: tr('home_subtitle'),
///   )
///
/// For pages with a "count + caption" pattern, use [SectionHeader.bar]
/// which prepends a thick coloured rule:
///
///   SectionHeader.bar(
///     title: '${items.length} gods',
///     subtitle: tr('tap_hint'),
///   )
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool withBar;
  final TextAlign textAlign;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.textAlign = TextAlign.start,
  }) : withBar = false;

  const SectionHeader.bar({
    super.key,
    required this.title,
    this.subtitle,
    this.textAlign = TextAlign.start,
  }) : withBar = true;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      fontSize: withBar ? 13 : 22,
      fontWeight: withBar ? FontWeight.w600 : FontWeight.w700,
      color: withBar ? AppColors.primary : AppColors.textDark,
      letterSpacing: withBar ? 0.5 : 0,
      fontFamily: 'Poppins',
      fontFamilyFallback: const ['NotoSans'],
    );
    final subtitleStyle = TextStyle(
      fontSize: withBar ? 12 : 14,
      color: AppColors.textMuted,
      fontFamily: 'Poppins',
      fontFamilyFallback: const ['NotoSans'],
    );

    final textCol = Column(
      crossAxisAlignment: _alignToColumn(textAlign),
      children: [
        Text(title, style: titleStyle, textAlign: textAlign),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: subtitleStyle, textAlign: textAlign),
        ],
      ],
    );

    if (!withBar) return textCol;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 4,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: textCol),
      ],
    );
  }

  CrossAxisAlignment _alignToColumn(TextAlign a) {
    switch (a) {
      case TextAlign.center:
        return CrossAxisAlignment.center;
      case TextAlign.end:
      case TextAlign.right:
        return CrossAxisAlignment.end;
      default:
        return CrossAxisAlignment.start;
    }
  }
}
