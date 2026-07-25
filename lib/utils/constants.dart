import 'package:flutter/material.dart';

import '../services/remote_config_service.dart';

/// Design tokens — colours, gradients, radii, durations.
///
/// The Japa Counter design language: **bright, warm, "happy"** with a
/// saffron→gold devotional palette, soft brand-tinted shadows, decorative
/// typography ornaments, generous rounding, and editorial section
/// headers. Keep it consistent across the app — see "Design system"
/// in CLAUDE.md for the full rationale and component recipes.
///
/// To re-brand further: replace the colours in [AppColors] and the
/// gradient stops in [AppGradients]. Everything else (radii, durations,
/// shadows) should stay — they're carefully tuned for the
/// senior-friendly, India-focused audience the app targets.
class AppColors {
  // ── Brand ──────────────────────────────────────────────────────────────
  // Devotional saffron-gold palette. Replaces the original lavender/coral
  // palette inherited from the shayari template. The hues are tuned for
  // a Hindu prayer audience: saffron carries sacred/auspicious meaning,
  // gold reads as divine, deep maroon as grounding traditional ink.

  /// Hero brand colour — rich saffron. Used for AppBar text/icons,
  /// primary buttons, active state in pickers, decorative accents.
  static const Color primary = Color(0xFFE85A1A);

  /// Deeper rust/maroon for high-emphasis text on light bg, wordmarks,
  /// pills sitting on white.
  static const Color primaryDark = Color(0xFFA8390C);

  /// Secondary accent — warm terracotta. Gradient mid-stops, warm
  /// decorative highlights.
  static const Color secondary = Color(0xFFE07A5F);

  /// Tertiary accent — temple gold. Lit beads on the mala, "premium"
  /// highlights, festival callouts that need pop without shouting.
  static const Color accent = Color(0xFFF4B942);

  // ── Surfaces ───────────────────────────────────────────────────────────
  /// App-wide light background. Soft warm cream — temple-parchment feel,
  /// easy on the eyes for long japa sessions, pairs naturally with the
  /// saffron-gold logo.
  static const Color background = Color(0xFFFFF8EC);

  /// Card / sheet surface. Pure white pops against [background].
  static const Color surface = Colors.white;

  /// Subtle card alternate — soft peach cream for tinted cards, chips.
  static const Color cardBg = Color(0xFFFFE8C8);

  /// Hairline dividers — warm sand.
  static const Color divider = Color(0xFFF0DCC0);

  // ── Text ───────────────────────────────────────────────────────────────
  /// Primary body text — deep brown-maroon, warmer than near-black.
  /// Echoes the traditional ink colour of Hindu manuscripts.
  static const Color textDark = Color(0xFF3A1A0A);

  /// Secondary / muted body text — warm brown.
  static const Color textMuted = Color(0xFF7A5A3E);

  /// Text rendered on top of photos. Pair with [shadowOnPhoto].
  static const Color textOnPhoto = Colors.white;

  // ── Functional ─────────────────────────────────────────────────────────
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFE65100);
  static const Color error = Color(0xFFC62828);
}

/// Branded gradient recipes. Apply via
/// `LinearGradient(colors: AppGradients.brand)`.
class AppGradients {
  /// Default brand gradient — saffron to temple-gold. Used on hero
  /// banners and full-bleed devotional callouts.
  static const List<Color> brand = [
    Color(0xFFE85A1A),
    Color(0xFFF4B942),
  ];

  /// Light brand gradient — softer warm cream cascade for card
  /// backgrounds where text will sit on top.
  static const List<Color> brandSoft = [
    Color(0xFFFFD8A8),
    Color(0xFFFFE8C8),
    Color(0xFFFFF4E0),
  ];

  /// Dark scrim for photo overlays. Apply top-to-bottom so the bottom
  /// edge is darkest (where text sits).
  static const List<Color> photoScrim = [
    Colors.transparent,
    Color(0x55000000), // 33% black
    Color(0xCC000000), // 80% black
  ];

  /// Brand-tinted scrim — gives photos a hint of brand identity
  /// without losing photo character. Use over Pixabay/Unsplash
  /// backgrounds.
  static List<Color> brandedScrim = [
    Colors.transparent,
    AppColors.primary.withValues(alpha: 0.35),
    Colors.black.withValues(alpha: 0.78),
  ];

  /// Lighter variant for tiles that sit on a colourful gradient while
  /// their photo loads — no black at all, only brand maroon, so loading
  /// tiles stay warm instead of reading as dark holes. Text stays
  /// legible thanks to [AppSpec.textOnPhotoShadow].
  static List<Color> brandedScrimSoft = [
    Colors.transparent,
    AppColors.primary.withValues(alpha: 0.14),
    AppColors.primaryDark.withValues(alpha: 0.62),
  ];

  /// Six palette pairs for staggered list items (god picker tiles,
  /// gradient list cards). All sit within the warm saffron/gold/rose
  /// devotional family so adjacent tiles read as varied but coherent
  /// — no jarring blue or teal that breaks the sacred mood.
  static const List<List<Color>> palette = [
    [Color(0xFFE85A1A), Color(0xFFFF9A52)], // saffron
    [Color(0xFFF4B942), Color(0xFFFFE0A8)], // temple gold
    [Color(0xFFC04A2E), Color(0xFFE87858)], // terracotta
    [Color(0xFFF08020), Color(0xFFFFC868)], // marigold
    [Color(0xFFA53860), Color(0xFFD67890)], // deep rose / lotus
    [Color(0xFFA87850), Color(0xFFD8B898)], // sandalwood
  ];
}

/// Spacing, radii, and motion constants. The template uses **generous
/// rounding** (16-20 dp) and **soft branded shadows** (not gray) — both
/// signal "modern" without screaming for attention.
class AppSpec {
  // ── Border radius ──────────────────────────────────────────────────────
  /// Pills, chips, count badges — fully rounded.
  static const double pillRadius = 99;

  /// Cards on home grid, content tiles.
  static const double cardRadius = 20;

  /// Buttons, dialogs, small surfaces.
  static const double surfaceRadius = 16;

  /// Inputs, small chips.
  static const double inputRadius = 12;

  // ── Tap targets ────────────────────────────────────────────────────────
  /// Minimum tap target for senior-friendly buttons.
  /// Exceeds Android's 48 dp recommendation.
  static const double minTapTarget = 60;

  /// Wider variant for primary actions in toolbars.
  static const double comfortableTapTarget = 72;

  // ── Motion ─────────────────────────────────────────────────────────────
  /// Press-scale animation duration (button tap shrink/expand).
  static const Duration pressScale = Duration(milliseconds: 120);

  /// Entrance fade-up duration for list items.
  static const Duration listEntrance = Duration(milliseconds: 420);

  /// Stagger between consecutive list items (first ~6 in a list).
  static const Duration listStaggerStep = Duration(milliseconds: 70);

  /// Smooth crossfade for image stages, theme changes.
  static const Duration crossfade = Duration(milliseconds: 450);

  // ── Shadows ────────────────────────────────────────────────────────────
  /// Branded card shadow — tinted with primary instead of gray. Subtle
  /// enough to read as elevation, coloured enough to feel intentional.
  static List<BoxShadow> brandShadow = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.12),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];

  /// Stronger branded shadow for hero cards / featured items.
  static List<BoxShadow> heroShadow = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.18),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];

  /// Text shadow used over photos. Apply via Text(style: TextStyle(
  /// shadows: AppSpec.textOnPhotoShadow)).
  static const List<Shadow> textOnPhotoShadow = [
    Shadow(blurRadius: 6, color: Colors.black54),
  ];
}

/// Runtime configuration. Holds keys/IDs resolved at runtime — never
/// bake secrets into source. Values come from
/// `--dart-define-from-file=secrets.json` at build time, with Remote
/// Config overrides where appropriate.
///
/// Extend this class per project: add a getter for each third-party
/// API you integrate. Read the key from `String.fromEnvironment(...)`
/// so `secrets.json` is the source of truth.
class ApiConfig {
  static const String _bakedPixabayKey =
      String.fromEnvironment('PIXABAY_API_KEY', defaultValue: '');

  /// Remote Config wins so a burnt key can be rotated without a release.
  static String get pixabayApiKey {
    final remote = RemoteConfigService.pixabayKey.value;
    return remote.isNotEmpty ? remote : _bakedPixabayKey;
  }
}
