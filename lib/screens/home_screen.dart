import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:cached_network_image/cached_network_image.dart';

import '../l10n/app_strings.dart';
import '../models/god.dart';
import '../services/ad_service.dart';
import '../services/japa_store.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/analytics_service.dart';
import '../services/locale_service.dart';
import '../services/remote_config_service.dart';
import '../services/share_app_service.dart';
import '../services/update_service.dart';
import '../utils/constants.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/marquee_text.dart';
import '../widgets/notifications_off_banner.dart';
import '../widgets/press_scale.dart';
import '../widgets/progressive_image.dart';
import '../widgets/section_header.dart';
import '../widgets/shloka_picker.dart';
import 'counter_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

bool _matchesQuery(God g, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  if (g.key.replaceFirst('god_', '').toLowerCase().contains(q)) return true;
  if (g.names.values.any((v) => v.toLowerCase().contains(q))) return true;
  final local = kStrings[g.key];
  return local?.values.any((v) => v.toLowerCase().contains(q)) ?? false;
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    AppLog.screen('home_god_select');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      FocusManager.instance.primaryFocus?.unfocus();
      UpdateService.checkAndPrompt();
      if (mounted) {
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) await showFeedbackDialogIfReady(context);
        if (mounted) await _maybeAskNotify();
      }
    });
  }

  Future<void> _maybeAskNotify() async {
    if (await NotificationService.hasBeenPrompted) return;
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr('notif_title'),
          style: const TextStyle(fontFamilyFallback: ['NotoSans']),
        ),
        content: Text(
          tr('notif_body'),
          style: const TextStyle(
            height: 1.45,
            fontFamilyFallback: ['NotoSans'],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('not_now')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('continue_label')),
          ),
        ],
      ),
    );
    await NotificationService.markPrompted();
    if (yes == true) {
      final granted = await NotificationService.requestPermission();
      AppLog.event('notif_optin', params: {'granted': granted});
    } else {
      AppLog.event('notif_prompt_declined');
    }
  }

  /// Toggling the daily reminder is a separate decision from the generic
  /// notification permission above — someone can want announcements but not
  /// a daily nudge, or vice versa. Requests the OS permission here too,
  /// since a user may reach this toggle without ever having seen the
  /// generic dialog (e.g. it was declined, then they changed their mind
  /// just for this one feature).
  Future<void> _toggleDailyReminder(bool turningOn) async {
    if (turningOn) {
      final granted = await NotificationService.requestPermission();
      if (!granted) return;
      await NotificationService.scheduleDailyMorning(
        title: tr('daily_reminder_title'),
        body: tr('daily_reminder_body'),
      );
    } else {
      await NotificationService.cancelDaily();
    }
    await SettingsService.setDailyReminder(turningOn);
    AppLog.event('settings_daily_reminder', params: {'on': turningOn});
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCounter(God god) async {
    FocusManager.instance.primaryFocus?.unfocus();
    AppLog.event('god_select', params: {'god': god.key});

    int shlokaIndex = 0;
    if (god.shlokas.length > 1) {
      final stored = JapaStore.shlokaIndexFor(god.key);
      final storedValid = stored != null && stored < god.shlokas.length;
      if (storedValid) {
        // A choice was already made for this mala — honour it even if
        // the user picked it and backed out without counting a single
        // bead yet. It only clears on mala completion or manual reset.
        shlokaIndex = stored;
      } else {
        final lang = LocaleService.locale.value;
        final chosen = await showShlokaPicker(
          context,
          godName: god.nameFor(lang),
          shlokas: god.shlokas,
        );
        if (chosen == null) return; // dismissed without confirming
        shlokaIndex = chosen;
        await JapaStore.setShlokaIndex(god.key, shlokaIndex);
        AppLog.event('shloka_picked',
            params: {'god': god.key, 'index': shlokaIndex});
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CounterScreen(
          godNameKey: god.key,
          godNames: god.names,
          initialShlokaIndex: shlokaIndex,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _confirmDailyResetChange(bool turningOn) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tr('reset_daily_mala'),
          style: const TextStyle(fontFamilyFallback: ['NotoSans']),
        ),
        content: Text(
          turningOn
              ? tr('reset_daily_on_explain')
              : tr('reset_daily_off_explain'),
          style: const TextStyle(
            height: 1.45,
            fontFamilyFallback: ['NotoSans'],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('ok')),
          ),
        ],
      ),
    );
    if (yes == true) {
      await SettingsService.setResetDailyMala(turningOn);
      AppLog.event('settings_reset_daily_mala', params: {'on': turningOn});
    }
  }

  void _openHistory() {
    FocusManager.instance.primaryFocus?.unfocus();
    AppLog.event('history_open');
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HistoryScreen()),
    );
  }

  void _openRequestSheet(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    AppLog.event('god_request_open');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RequestGodSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, _, __) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(tr('app_name')),
        ),
        drawer: _HomeDrawer(
          onOpenHistory: _openHistory,
          onRequestDailyResetChange: _confirmDailyResetChange,
          onToggleDailyReminder: _toggleDailyReminder,
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: tr('god_select_title'),
                  subtitle: tr('god_select_subtitle'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  style: const TextStyle(fontFamilyFallback: ['NotoSans']),
                  decoration: InputDecoration(
                    hintText: tr('search_gods_hint'),
                    hintStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontFamilyFallback: ['NotoSans'],
                    ),
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.primary),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.textMuted),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpec.pillRadius),
                      borderSide: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpec.pillRadius),
                      borderSide: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpec.pillRadius),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const NotificationsOffBanner(),
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: RemoteConfigService.godsJson,
                    builder: (context, raw, __) {
                      final lang = LocaleService.locale.value;
                      final allGods = parseGods(raw);
                      final gods = allGods
                          .where((g) => _matchesQuery(g, _query))
                          .toList()
                        ..sort((a, b) =>
                            a.nameFor(lang).compareTo(b.nameFor(lang)));
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_query.trim().isEmpty)
                            ValueListenableBuilder<String?>(
                              valueListenable: JapaStore.recentGod,
                              builder: (_, recentKey, __) {
                                final inProgress = allGods
                                    .where((g) =>
                                        JapaStore.rawCountFor(g.key) > 0 ||
                                        g.key == recentKey)
                                    .toList()
                                  ..sort((a, b) {
                                    if (a.key == recentKey) return -1;
                                    if (b.key == recentKey) return 1;
                                    return JapaStore.rawCountFor(b.key)
                                        .compareTo(JapaStore.rawCountFor(a.key));
                                  });
                                if (inProgress.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: SizedBox(
                                    height: 86,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      clipBehavior: Clip.none,
                                      itemCount: inProgress.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 10),
                                      itemBuilder: (_, i) => SizedBox(
                                        width: 272,
                                        child: _ContinueCard(
                                          god: inProgress[i],
                                          lang: lang,
                                          onTap: () =>
                                              _openCounter(inProgress[i]),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          Expanded(
                            child: GridView.builder(
                              padding: const EdgeInsets.only(bottom: 8),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.92,
                              ),
                              itemCount: gods.length + 1,
                              itemBuilder: (_, i) => i == gods.length
                                  ? _RequestGodTile(
                                      onTap: () => _openRequestSheet(context))
                                  : _GodTile(
                                      index: i,
                                      god: gods[i],
                                      onTap: () => _openCounter(gods[i]),
                                    ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: const SafeArea(
          top: false,
          child: BannerAdWidget(),
        ),
      ),
    );
  }
}

class _DailyResetSettingTile extends StatelessWidget {
  final Future<void> Function(bool turningOn) onRequestChange;

  const _DailyResetSettingTile({required this.onRequestChange});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsService.resetDailyMala,
      builder: (_, on, __) => SwitchListTile(
        value: on,
        onChanged: (v) => onRequestChange(v),
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.accent.withValues(alpha: 0.45),
        secondary: Icon(
          Icons.today_rounded,
          size: 22,
          color: on ? AppColors.primary : AppColors.textMuted,
        ),
        title: Text(
          tr('reset_daily_mala'),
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

class _DailyReminderSettingTile extends StatelessWidget {
  final Future<void> Function(bool turningOn) onRequestChange;

  const _DailyReminderSettingTile({required this.onRequestChange});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsService.dailyReminder,
      builder: (_, on, __) => SwitchListTile(
        value: on,
        onChanged: (v) => onRequestChange(v),
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.accent.withValues(alpha: 0.45),
        secondary: Icon(
          Icons.notifications_active_rounded,
          size: 22,
          color: on ? AppColors.primary : AppColors.textMuted,
        ),
        title: Text(
          tr('daily_reminder_toggle'),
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

class _HomeDrawer extends StatefulWidget {
  final VoidCallback onOpenHistory;
  final Future<void> Function(bool turningOn) onRequestDailyResetChange;
  final Future<void> Function(bool turningOn) onToggleDailyReminder;

  const _HomeDrawer({
    required this.onOpenHistory,
    required this.onRequestDailyResetChange,
    required this.onToggleDailyReminder,
  });

  @override
  State<_HomeDrawer> createState() => _HomeDrawerState();
}

class _HomeDrawerState extends State<_HomeDrawer> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() => _version = 'v${info.version} (${info.buildNumber})');
      }
    } catch (_) {/* non-critical; leave blank */}
  }

  void _closeThen(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, lang, __) => Drawer(
        backgroundColor: AppColors.background,
        child: SafeArea(
          child: Column(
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
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/app_logo.png',
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.self_improvement_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('app_name'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    const SizedBox(height: 6),
                    ListTile(
                      leading: const Icon(Icons.calendar_month_rounded,
                          color: AppColors.primary),
                      title: Text(
                        tr('history_title'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                      onTap: () => _closeThen(context, widget.onOpenHistory),
                    ),
                    ListTile(
                      leading: const Icon(Icons.share_rounded,
                          color: AppColors.primary),
                      title: Text(
                        tr('share_app'),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                      onTap: () =>
                          _closeThen(context, ShareAppService.shareLink),
                    ),
                    const Divider(height: 24, color: AppColors.divider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: Text(
                        tr('settings').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: AppColors.textMuted,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ),
                    _DailyResetSettingTile(
                      onRequestChange: widget.onRequestDailyResetChange,
                    ),
                    _DailyReminderSettingTile(
                      onRequestChange: widget.onToggleDailyReminder,
                    ),
                    const Divider(height: 24, color: AppColors.divider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                      child: Text(
                        tr('language').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: AppColors.textMuted,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ),
                    RadioGroup<String>(
                      groupValue: lang,
                      onChanged: (v) async {
                        if (v == null) return;
                        await LocaleService.setLocale(v);
                        AppLog.event('lang_change', params: {'code': v});
                      },
                      child: Column(
                        children: [
                          for (final code in LocaleService.supported)
                            RadioListTile<String>(
                              value: code,
                              dense: true,
                              activeColor: AppColors.primary,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              title: Text(
                                LocaleService.labelFor(code),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                  fontFamilyFallback: ['NotoSans'],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  color: AppColors.cardBg,
                  border: Border(
                    top: BorderSide(color: AppColors.divider, width: 1),
                  ),
                ),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: _version.isEmpty ? 0 : 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tr('app_name'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _version,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final God god;
  final String lang;
  final VoidCallback onTap;

  const _ContinueCard({
    required this.god,
    required this.lang,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final count = JapaStore.countFor(god.key);
    final name = god.nameFor(lang);
    final pal = AppGradients
        .palette[god.key.hashCode.abs() % AppGradients.palette.length];
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpec.surfaceRadius),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.4),
          ),
          boxShadow: AppSpec.brandShadow,
        ),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 46,
                height: 46,
                child: god.imageUrl.isEmpty
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: pal,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            name.isEmpty ? '?' : name.characters.first,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              fontFamilyFallback: ['NotoSans'],
                            ),
                          ),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: god.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => DecoratedBox(
                          decoration: BoxDecoration(color: pal.first),
                        ),
                        errorWidget: (_, __, ___) => DecoratedBox(
                          decoration: BoxDecoration(color: pal.first),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('continue_japa').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppColors.textMuted,
                      fontFamilyFallback: ['NotoSans'],
                    ),
                  ),
                  const SizedBox(height: 2),
                  MarqueeText(
                    name,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                      fontFamilyFallback: ['NotoSans'],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: count / 108,
                            minHeight: 5,
                            backgroundColor: AppColors.divider,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$count/108',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.play_circle_fill_rounded,
              size: 34,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _GodTile extends StatelessWidget {
  final int index;
  final God god;
  final VoidCallback onTap;

  const _GodTile({
    required this.index,
    required this.god,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = god.nameFor(LocaleService.locale.value);
    return PressScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpec.cardRadius),
          boxShadow: AppSpec.brandShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSpec.cardRadius),
          child: god.imageUrl.isEmpty
              ? _GradientFace(index: index, name: name)
              : _PhotoFace(
                  index: index,
                  imageUrl: god.imageUrl,
                  name: name,
                ),
        ),
      ),
    );
  }
}

class _PhotoFace extends StatelessWidget {
  final int index;
  final String imageUrl;
  final String name;

  const _PhotoFace({
    required this.index,
    required this.imageUrl,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _GradientFace(index: index, name: name),
        ProgressiveImage(
          largeUrl: imageUrl,
          fallbackColor: Colors.transparent,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppGradients.brandedScrimSoft,
              stops: const [0.4, 0.72, 1],
            ),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              MarqueeText(
                name,
                style: const TextStyle(
                  color: AppColors.textOnPhoto,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  shadows: AppSpec.textOnPhotoShadow,
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 26,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RequestGodTile extends StatelessWidget {
  final VoidCallback onTap;

  const _RequestGodTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpec.cardRadius),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            width: 1.4,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 30,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                tr('request_god_tile'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestGodSheet extends StatefulWidget {
  const _RequestGodSheet();

  @override
  State<_RequestGodSheet> createState() => _RequestGodSheetState();
}

class _RequestGodSheetState extends State<_RequestGodSheet> {
  final _nameCtrl = TextEditingController();
  final _shlokaCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  XFile? _image;
  bool _sending = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shlokaCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _image = picked);
        AppLog.event('god_request_image_picked');
      }
    } catch (e, s) {
      AppLog.error(e, s, reason: 'god_request image pick failed');
    }
  }

  Future<void> _send() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _sending = true);

    final to = RemoteConfigService.supportEmail.value;
    final subject = 'Japa Counter - God Request: $name';
    final shloka = _shlokaCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    final body = [
      'God / Goddess: $name',
      if (shloka.isNotEmpty) 'Shloka: $shloka',
      if (note.isNotEmpty) 'Note: $note',
      'App language: ${LocaleService.locale.value}',
    ].join('\n');

    try {
      await FlutterEmailSender.send(Email(
        recipients: [to],
        subject: subject,
        body: body,
        attachmentPaths: _image != null ? [_image!.path] : const [],
      ));
      AppLog.event('god_request_sent',
          params: {'has_image': _image != null, 'via': 'email_sender'});
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      final ok = await _mailtoFallback(to, subject, body);
      if (ok) {
        AppLog.event('god_request_sent',
            params: {'has_image': _image != null, 'via': 'mailto'});
        if (mounted) Navigator.of(context).pop();
      } else if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(ClipboardData(text: to));
        messenger.showSnackBar(SnackBar(
          content: Text('${tr('request_email_error')} $to'),
          duration: const Duration(seconds: 5),
        ));
        if (mounted) setState(() => _sending = false);
      }
    }
  }

  Future<bool> _mailtoFallback(String to, String subject, String body) async {
    try {
      final uri = Uri(
        scheme: 'mailto',
        path: to,
        query: 'subject=${Uri.encodeComponent(subject)}'
            '&body=${Uri.encodeComponent(body)}',
      );
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, _, __) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            16 + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('request_god_title'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  fontFamily: 'Poppins',
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('request_god_subtitle'),
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textMuted,
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(fontFamilyFallback: ['NotoSans']),
                decoration: InputDecoration(
                  hintText: tr('request_god_name_hint'),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _shlokaCtrl,
                maxLines: 2,
                style: const TextStyle(fontFamilyFallback: ['NotoSans']),
                decoration: InputDecoration(
                  hintText: tr('request_god_shloka_hint'),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                style: const TextStyle(fontFamilyFallback: ['NotoSans']),
                decoration: InputDecoration(
                  hintText: tr('request_god_note_hint'),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    borderSide: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              PressScale(
                onTap: _pickImage,
                child: Container(
                  height: _image == null ? 56 : 120,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpec.inputRadius),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _image == null
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_photo_alternate_outlined,
                                color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(
                              tr('attach_image'),
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                                fontFamilyFallback: ['NotoSans'],
                              ),
                            ),
                          ],
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(File(_image!.path), fit: BoxFit.cover),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  tr('change_image'),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFamilyFallback: ['NotoSans'],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _nameCtrl,
                  builder: (_, value, __) => ElevatedButton.icon(
                    onPressed:
                        _sending || value.text.trim().isEmpty ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded, size: 20),
                    label: Text(
                      tr('send_request'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamilyFallback: ['NotoSans'],
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppSpec.surfaceRadius),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientFace extends StatelessWidget {
  final int index;
  final String name;

  const _GradientFace({required this.index, required this.name});

  @override
  Widget build(BuildContext context) {
    final pal = AppGradients.palette[index % AppGradients.palette.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pal,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 10,
            top: -6,
            child: Text(
              'ॐ',
              style: TextStyle(
                fontSize: 72,
                height: 1,
                color: Color(0x33FFFFFF),
                fontWeight: FontWeight.w800,
                fontFamilyFallback: ['NotoSans'],
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  shadows: AppSpec.textOnPhotoShadow,
                  fontFamilyFallback: ['NotoSans'],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
