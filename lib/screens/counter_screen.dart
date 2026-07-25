import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../models/god.dart';
import '../services/japa_store.dart';
import '../services/locale_service.dart';
import '../services/remote_config_service.dart';
import '../services/settings_service.dart';
import '../services/sound_service.dart';
import '../utils/constants.dart';
import '../widgets/press_scale.dart';
import '../widgets/shloka_picker.dart';

const int _kMalaSize = 108;

const String _kCommonShloka =
    'त्वमेव माता च पिता त्वमेव, त्वमेव बन्धुश्च सखा त्वमेव।\n'
    'त्वमेव विद्या द्रविणं त्वमेव, त्वमेव सर्वं मम देव देव॥';

enum MalaStyle {
  tulsi(
    labelKey: 'mala_tulsi',
    beadAsset: 'assets/mala/tulsi_bead.png',
    sumeruAsset: 'assets/mala/tulsi_sumeru.png',
  ),
  rudraksha(
    labelKey: 'mala_rudraksha',
    beadAsset: 'assets/mala/rudraksha_bead.png',
    sumeruAsset: 'assets/mala/rudraksha_sumeru.png',
  );

  final String labelKey;
  final String beadAsset;
  final String sumeruAsset;

  const MalaStyle({
    required this.labelKey,
    required this.beadAsset,
    required this.sumeruAsset,
  });
}

class CounterScreen extends StatefulWidget {
  final String godNameKey;
  final Map<String, String> godNames;
  final int initialShlokaIndex;

  const CounterScreen({
    super.key,
    required this.godNameKey,
    this.godNames = const {},
    this.initialShlokaIndex = 0,
  });

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState extends State<CounterScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _count = 0;
  int _shlokaIndex = 0;
  MalaStyle _style = MalaStyle.tulsi;

  int get _malasToday =>
      JapaStore.malasOnDay(widget.godNameKey, DateTime.now());

  @override
  void initState() {
    super.initState();
    AppLog.screen('counter');
    AppLog.setKey('god', widget.godNameKey);
    _count = JapaStore.countFor(widget.godNameKey);
    _shlokaIndex = widget.initialShlokaIndex;
    JapaStore.setRecent(widget.godNameKey);
  }

  Future<void> _buzz({bool complete = false}) async {
    if (!SettingsService.vibration.value) return;
    final strength = SettingsService.vibrationStrength.value.clamp(30, 255);
    final t = (strength - 30) / 225.0;
    final ms = complete ? (350 + t * 350).round() : (12 + t * 48).round();
    try {
      if (await Vibration.hasVibrator() == true) {
        Vibration.vibrate(duration: ms, amplitude: strength);
        return;
      }
    } catch (_) {}
    HapticFeedback.mediumImpact();
  }

  void _increment() {
    _buzz();
    setState(() {
      _count++;
      if (_count >= _kMalaSize) {
        _count = 0;
        JapaStore.recordMala(widget.godNameKey);
        JapaStore.clearShlokaIndex(widget.godNameKey);
        _buzz(complete: true);
        if (SettingsService.completionSound.value) {
          SoundService.playMalaComplete();
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(tr('mala_complete')),
            duration: const Duration(milliseconds: 1400),
            backgroundColor: AppColors.primary,
          ));
        AppLog.event('mala_complete', params: {'god': widget.godNameKey});
      }
    });
    JapaStore.setCount(widget.godNameKey, _count);
  }

  Future<void> _confirmReset() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('counter_reset_confirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('cancel'))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('ok'))),
        ],
      ),
    );
    if (yes == true && mounted) {
      setState(() => _count = 0);
      JapaStore.setCount(widget.godNameKey, 0);
      JapaStore.clearShlokaIndex(widget.godNameKey);
      AppLog.event('counter_reset', params: {'god': widget.godNameKey});
    }
  }

  void _setStyle(MalaStyle s) {
    if (s == _style) return;
    setState(() => _style = s);
    AppLog.event('mala_style_change', params: {'style': s.name});
  }

  God? _liveGod(String raw) {
    for (final g in parseGods(raw)) {
      if (g.key == widget.godNameKey) return g;
    }
    return null;
  }

  String _godName(God? live, String lang) {
    final liveName = live?.nameFor(lang) ?? '';
    if (liveName.isNotEmpty && liveName != widget.godNameKey) return liveName;
    final fromWidget = widget.godNames[lang] ?? widget.godNames['en'];
    if (fromWidget != null && fromWidget.isNotEmpty) return fromWidget;
    if (widget.godNames.isNotEmpty) return widget.godNames.values.first;
    return tr(widget.godNameKey);
  }

  String _shloka(God? live, String lang) {
    final shlokas = live?.shlokas ?? const [];
    if (shlokas.isEmpty) return _kCommonShloka;
    final text = live!.shlokaTextAt(_shlokaIndex, lang);
    return text.isNotEmpty ? text : _kCommonShloka;
  }

  Future<void> _changeShloka(God? live) async {
    final shlokas = live?.shlokas ?? const [];
    if (shlokas.length < 2) return;
    final lang = LocaleService.locale.value;
    final chosen = await showShlokaPicker(
      context,
      godName: _godName(live, lang),
      shlokas: shlokas,
      initialIndex: _shlokaIndex,
    );
    if (chosen == null || !mounted) return;
    setState(() => _shlokaIndex = chosen);
    await JapaStore.setShlokaIndex(widget.godNameKey, chosen);
    AppLog.event('shloka_changed',
        params: {'god': widget.godNameKey, 'index': chosen});
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, lang, __) => ValueListenableBuilder<String>(
        valueListenable: RemoteConfigService.godsJson,
        builder: (context, godsRaw, __) {
          final live = _liveGod(godsRaw);
          return Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_godName(live, lang)),
          actions: [
            TextButton.icon(
              onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
              icon: const Icon(Icons.menu_rounded,
                  size: 20, color: AppColors.primary),
              label: Text(
                tr('menu'),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
            ),
          ],
        ),
        endDrawer: _CounterSettingsDrawer(onBuzzPreview: () => _buzz()),
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/mala/japa_bg.png',
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            SafeArea(
              top: false,
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 6),
                  _CounterHeader(
                    count: _count,
                    total: _kMalaSize,
                    malas: _malasToday,
                  ),
                  const SizedBox(height: 10),
                  _ShlokaCard(
                    shloka: _shloka(live, lang),
                    canChange: (live?.shlokas.length ?? 0) > 1,
                    onChange: () => _changeShloka(live),
                  ),
                  const SizedBox(height: 10),
                  _MalaStyleChips(selected: _style, onSelected: _setStyle),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _increment,
                      onVerticalDragEnd: (details) {
                        final v = details.primaryVelocity ?? 0;
                        if (v > 150) _increment();
                      },
                      child: _MalaStrand(
                        count: _count,
                        malas: _malasToday,
                        style: _style,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.spa_rounded,
                          size: 20,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('counter_tap_hint'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                            fontFamilyFallback: ['NotoSans'],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 6, 0, 10),
                    child: Center(
                      child: PressScale(
                        onTap: _confirmReset,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppSpec.pillRadius),
                            border: Border.all(
                              color: AppColors.textMuted.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.refresh_rounded,
                                  size: 15, color: AppColors.textMuted),
                              const SizedBox(width: 6),
                              Text(
                                tr('counter_reset'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                  fontFamilyFallback: ['NotoSans'],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: const SafeArea(
          top: false,
          child: BannerAdWidget(),
        ),
          );
        },
      ),
    );
  }
}

class _CounterSettingsDrawer extends StatelessWidget {
  final VoidCallback onBuzzPreview;

  const _CounterSettingsDrawer({required this.onBuzzPreview});

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AppColors.textMuted,
          fontFamilyFallback: ['NotoSans'],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: AppGradients.brand,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.tune_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    tr('menu'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      fontFamilyFallback: ['NotoSans'],
                    ),
                  ),
                ],
              ),
            ),
            _sectionLabel(tr('vibration')),
            _SettingSwitchTile(
              icon: Icons.vibration_rounded,
              label: tr('vibration'),
              setting: SettingsService.vibration,
              onChanged: (v) {
                SettingsService.setVibration(v);
                AppLog.event('settings_vibration', params: {'on': v});
                if (v) onBuzzPreview();
              },
            ),
            _VibrationStrengthTile(onPreview: onBuzzPreview),
            const Divider(height: 8, color: AppColors.divider),
            _sectionLabel(tr('completion_sound')),
            _SettingSwitchTile(
              icon: Icons.notifications_active_rounded,
              label: tr('completion_sound'),
              setting: SettingsService.completionSound,
              onChanged: (v) {
                SettingsService.setCompletionSound(v);
                AppLog.event('settings_completion_sound', params: {'on': v});
                if (v) SoundService.playMalaComplete();
              },
            ),
            const _SoundVolumeTile(),
            const Divider(height: 8, color: AppColors.divider),
            _sectionLabel(tr('hide_ads')),
            _SettingSwitchTile(
              icon: Icons.block_rounded,
              label: tr('hide_ads'),
              setting: SettingsService.hideAds,
              onChanged: (v) {
                SettingsService.setHideAds(v);
                AppLog.event('settings_hide_ads', params: {'on': v});
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _VibrationStrengthTile extends StatelessWidget {
  final VoidCallback onPreview;

  const _VibrationStrengthTile({required this.onPreview});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ValueListenableBuilder<bool>(
        valueListenable: SettingsService.vibration,
        builder: (_, vibrationOn, __) => ValueListenableBuilder<int>(
          valueListenable: SettingsService.vibrationStrength,
          builder: (_, strength, __) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('vibration_strength'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: vibrationOn
                        ? AppColors.textMuted
                        : AppColors.textMuted.withValues(alpha: 0.4),
                    fontFamilyFallback: const ['NotoSans'],
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.vibration_rounded,
                      size: 13,
                      color: vibrationOn
                          ? AppColors.textMuted
                          : AppColors.textMuted.withValues(alpha: 0.4),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8),
                          overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 14),
                        ),
                        child: Slider(
                          value: strength.clamp(30, 255).toDouble(),
                          min: 30,
                          max: 255,
                          activeColor: AppColors.primary,
                          inactiveColor: AppColors.divider,
                          onChanged: vibrationOn
                              ? (v) => SettingsService
                                  .setVibrationStrength(v.round())
                              : null,
                          onChangeEnd: vibrationOn
                              ? (v) {
                                  AppLog.event('settings_vibration_strength',
                                      params: {'value': v.round()});
                                  onPreview();
                                }
                              : null,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.vibration_rounded,
                      size: 20,
                      color: vibrationOn
                          ? AppColors.primary
                          : AppColors.textMuted.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingSwitchTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final ValueNotifier<bool> setting;
  final ValueChanged<bool> onChanged;

  const _SettingSwitchTile({
    required this.icon,
    required this.label,
    required this.setting,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      builder: (_, on, __) => SwitchListTile(
        value: on,
        onChanged: onChanged,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.accent.withValues(alpha: 0.45),
        secondary: Icon(
          icon,
          size: 20,
          color: on ? AppColors.primary : AppColors.textMuted,
        ),
        title: Text(
          label,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
            fontFamilyFallback: ['NotoSans'],
          ),
        ),
      ),
    );
  }
}

class _SoundVolumeTile extends StatelessWidget {
  const _SoundVolumeTile();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ValueListenableBuilder<bool>(
        valueListenable: SettingsService.completionSound,
        builder: (_, soundOn, __) => ValueListenableBuilder<int>(
          valueListenable: SettingsService.completionSoundVolume,
          builder: (_, volume, __) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('sound_volume'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: soundOn
                        ? AppColors.textMuted
                        : AppColors.textMuted.withValues(alpha: 0.4),
                    fontFamilyFallback: const ['NotoSans'],
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.volume_down_rounded,
                      size: 16,
                      color: soundOn
                          ? AppColors.textMuted
                          : AppColors.textMuted.withValues(alpha: 0.4),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8),
                          overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 14),
                        ),
                        child: Slider(
                          value: volume.clamp(10, 100).toDouble(),
                          min: 10,
                          max: 100,
                          activeColor: AppColors.primary,
                          inactiveColor: AppColors.divider,
                          onChanged: soundOn
                              ? (v) => SettingsService
                                  .setCompletionSoundVolume(v.round())
                              : null,
                          onChangeEnd: soundOn
                              ? (v) {
                                  AppLog.event('settings_sound_volume',
                                      params: {'value': v.round()});
                                  SoundService.playMalaComplete();
                                }
                              : null,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.volume_up_rounded,
                      size: 20,
                      color: soundOn
                          ? AppColors.primary
                          : AppColors.textMuted.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterHeader extends StatelessWidget {
  final int count;
  final int total;
  final int malas;

  const _CounterHeader({
    required this.count,
    required this.total,
    required this.malas,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 42,
                height: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                fontFamily: 'Poppins',
                letterSpacing: -0.5,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '/',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted.withValues(alpha: 0.6),
                ),
              ),
            ),
            Text(
              '$total',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FractionallySizedBox(
          widthFactor: 0.55,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: count / total),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: AppColors.divider,
                color: AppColors.accent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$malas ${tr('counter_malas_today')}',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
            fontFamilyFallback: ['NotoSans'],
          ),
        ),
      ],
    );
  }
}

class _ShlokaCard extends StatelessWidget {
  final String shloka;
  final bool canChange;
  final VoidCallback onChange;

  const _ShlokaCard({
    required this.shloka,
    this.canChange = false,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppGradients.brandSoft,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpec.surfaceRadius),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            shloka,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark.withValues(alpha: 0.85),
              fontFamily: 'NotoSans',
              fontFamilyFallback: const ['NotoSans'],
            ),
          ),
          if (canChange) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: PressScale(
                onTap: onChange,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpec.pillRadius),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.35),
                    ),
                    boxShadow: AppSpec.brandShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        tr('change_shloka'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MalaStyleChips extends StatelessWidget {
  final MalaStyle selected;
  final ValueChanged<MalaStyle> onSelected;

  const _MalaStyleChips({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final s in MalaStyle.values) ...[
          _StyleChip(
            style: s,
            isSelected: s == selected,
            onTap: () => onSelected(s),
          ),
          const SizedBox(width: 10),
        ],
      ]..removeLast(),
    );
  }
}

class _StyleChip extends StatelessWidget {
  final MalaStyle style;
  final bool isSelected;
  final VoidCallback onTap;

  const _StyleChip({
    required this.style,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpec.pillRadius),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.25),
            width: 1.2,
          ),
          boxShadow: isSelected ? AppSpec.brandShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: Image.asset(
                style.beadAsset,
                width: 22,
                height: 22,
                fit: BoxFit.cover,
                cacheWidth: 64,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              tr(style.labelKey),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.primaryDark,
                fontFamilyFallback: const ['NotoSans'],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MalaStrand extends StatelessWidget {
  final int count;
  final int malas;
  final MalaStyle style;

  static const int _aboveCount = 2;
  static const int _belowCount = 1;
  static const int _lapSlots = _kMalaSize + 1;

  const _MalaStrand({
    required this.count,
    required this.malas,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final height = c.maxHeight;
        final centerX = width / 2;
        final centerY = height / 2;
        final activeDiameter =
            [width * 0.40, height * 0.50, 150.0].reduce(math.min);
        final sumeruBase = activeDiameter * 1.4;
        const beadOverlapFraction = 0.22;
        final knotGap = -activeDiameter * beadOverlapFraction;

        final activeSlot = malas * _lapSlots + count;

        final entries = <_StrandEntry>[];
        for (var offset = -_aboveCount; offset <= _belowCount; offset++) {
          final slot = activeSlot - offset;
          if (slot < 0) continue;
          final isSumeru = slot % _lapSlots == _kMalaSize;
          final dist = offset.abs();
          final baseDiameter = isSumeru ? sumeruBase : activeDiameter;
          entries.add(_StrandEntry(
            slot: slot,
            offset: offset,
            isSumeru: isSumeru,
            baseDiameter: baseDiameter,
            blurSigma: dist == 0 ? 0.0 : dist * 1.5,
            opacity: (1.0 - dist * 0.2).clamp(0.0, 1.0),
          ));
        }
        final byOffset = {for (final e in entries) e.offset: e};

        final ys = <int, double>{0: centerY};
        var cursor = centerY;
        var prevHalf = (byOffset[0]?.baseDiameter ?? activeDiameter) / 2;
        for (var offset = 1; offset <= _belowCount; offset++) {
          final e = byOffset[offset];
          if (e == null) break;
          final half = e.baseDiameter / 2;
          cursor += prevHalf + half + knotGap;
          ys[offset] = cursor;
          prevHalf = half;
        }
        cursor = centerY;
        prevHalf = (byOffset[0]?.baseDiameter ?? activeDiameter) / 2;
        for (var offset = -1; offset >= -_aboveCount; offset--) {
          final e = byOffset[offset];
          if (e == null) break;
          final half = e.baseDiameter / 2;
          cursor -= prevHalf + half + knotGap;
          ys[offset] = cursor;
          prevHalf = half;
        }

        final children = <Widget>[];

        final renderOrder = [...entries]
          ..sort((a, b) => b.offset.abs().compareTo(a.offset.abs()));

        for (final e in renderOrder) {
          final y = ys[e.offset] ?? centerY;
          children.add(AnimatedPositioned(
            key: ValueKey<int>(e.slot),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: centerX - e.baseDiameter / 2,
            top: y - e.baseDiameter / 2,
            child: _AnimatedBeadSlot(
              asset: e.isSumeru ? style.sumeruAsset : style.beadAsset,
              baseDiameter: e.baseDiameter,
              blurSigma: e.blurSigma,
              opacity: e.opacity,
              glowStrength: e.isSumeru ? 1.8 : (e.offset == 0 ? 2.2 : 0.0),
            ),
          ));
        }

        children.add(Positioned(
          right: width * 0.12,
          top: centerY + activeDiameter * 0.55,
          child: const _BounceArrow(),
        ));

        return SizedBox(
          width: width,
          height: height,
          child: ClipRect(child: Stack(children: children)),
        );
      },
    );
  }
}

class _StrandEntry {
  final int slot;
  final int offset;
  final bool isSumeru;
  final double baseDiameter;
  final double blurSigma;
  final double opacity;

  _StrandEntry({
    required this.slot,
    required this.offset,
    required this.isSumeru,
    required this.baseDiameter,
    required this.blurSigma,
    required this.opacity,
  });
}

class _AnimatedBeadSlot extends StatelessWidget {
  static const _duration = Duration(milliseconds: 320);

  final String asset;
  final double baseDiameter;
  final double blurSigma;
  final double opacity;
  final double glowStrength;

  const _AnimatedBeadSlot({
    required this.asset,
    required this.baseDiameter,
    required this.blurSigma,
    required this.opacity,
    required this.glowStrength,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: blurSigma, end: blurSigma),
      duration: _duration,
      curve: Curves.easeOutCubic,
      builder: (_, sigma, child) => sigma > 0.05
          ? ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: child,
            )
          : child!,
      child: AnimatedOpacity(
        opacity: opacity,
        duration: _duration,
        curve: Curves.easeOutCubic,
        child: _Bead(
          asset: asset,
          diameter: baseDiameter,
          glowStrength: glowStrength,
        ),
      ),
    );
  }
}

class _BounceArrow extends StatefulWidget {
  const _BounceArrow();

  @override
  State<_BounceArrow> createState() => _BounceArrowState();
}

class _BounceArrowState extends State<_BounceArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _ctrl.value * 10),
        child: Opacity(
          opacity: 0.45 + _ctrl.value * 0.4,
          child: Icon(
            Icons.keyboard_double_arrow_down_rounded,
            size: 30,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }
}

class _Bead extends StatelessWidget {
  final String asset;
  final double diameter;
  final double glowStrength;

  const _Bead({
    required this.asset,
    required this.diameter,
    required this.glowStrength,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      width: diameter,
      height: diameter,
      cacheWidth: 256,
    );

    if (glowStrength <= 0) {
      return SizedBox(width: diameter, height: diameter, child: image);
    }

    return _PulsingGlow(
      diameter: diameter,
      glowStrength: glowStrength,
      child: image,
    );
  }
}

class _PulsingGlow extends StatefulWidget {
  final double diameter;
  final double glowStrength;
  final Widget child;

  const _PulsingGlow({
    required this.diameter,
    required this.glowStrength,
    required this.child,
  });

  @override
  State<_PulsingGlow> createState() => _PulsingGlowState();
}

class _PulsingGlowState extends State<_PulsingGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final pulse = 0.65 + _ctrl.value * 0.55;
        final strength = widget.glowStrength * pulse;
        return Container(
          width: widget.diameter,
          height: widget.diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.accent
                    .withValues(alpha: math.min(0.45 * strength, 0.95)),
                blurRadius: widget.diameter * 0.7 * strength,
                spreadRadius: widget.diameter * 0.16 * strength,
              ),
              BoxShadow(
                color: AppColors.accent
                    .withValues(alpha: math.min(0.85 * strength, 1.0)),
                blurRadius: widget.diameter * 0.18 * strength,
                spreadRadius: widget.diameter * 0.03 * strength,
              ),
            ],
          ),
          child: widget.child,
        );
      },
    );
  }
}
