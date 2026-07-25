import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/god.dart';
import '../services/analytics_service.dart';
import '../services/locale_service.dart';
import '../services/japa_store.dart';
import '../services/remote_config_service.dart';
import '../utils/constants.dart';
import '../widgets/marquee_text.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    AppLog.screen('history');
  }

  String _dayLabel(String dayKey, String lang) {
    final date = DateTime.tryParse(dayKey);
    if (date == null) return dayKey;
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return tr('today_label');
    }
    try {
      return DateFormat.yMMMMEEEEd(lang).format(date);
    } catch (_) {
      return DateFormat.yMMMMEEEEd().format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, lang, __) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(tr('history_title')),
        ),
        body: ValueListenableBuilder<int>(
          valueListenable: JapaStore.revision,
          builder: (context, _, __) {
            final days = JapaStore.history();
            final gods = {
              for (final g in parseGods(RemoteConfigService.godsJson.value))
                g.key: g,
            };
            if (days.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.spa_rounded,
                        size: 48,
                        color: AppColors.accent,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tr('history_empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                          fontFamilyFallback: ['NotoSans'],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: days.length,
              itemBuilder: (context, i) {
                final day = days[i];
                final total =
                    day.value.values.fold<int>(0, (sum, v) => sum + v);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 16,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _dayLabel(day.key, lang),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                                fontFamilyFallback: ['NotoSans'],
                              ),
                            ),
                          ),
                          Text(
                            '$total ${tr('malas_unit')}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                              fontFamilyFallback: ['NotoSans'],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpec.surfaceRadius),
                        boxShadow: AppSpec.brandShadow,
                      ),
                      child: Column(
                        children: [
                          for (final e in day.value.entries) ...[
                            _HistoryRow(
                              god: gods[e.key],
                              godKey: e.key,
                              malas: e.value,
                              lang: lang,
                            ),
                            if (e.key != day.value.keys.last)
                              const Divider(
                                height: 1,
                                indent: 64,
                                color: AppColors.divider,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final God? god;
  final String godKey;
  final int malas;
  final String lang;

  const _HistoryRow({
    required this.god,
    required this.godKey,
    required this.malas,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final name = god?.nameFor(lang) ?? tr(godKey);
    final imageUrl = god?.imageUrl ?? '';
    final pal = AppGradients
        .palette[godKey.hashCode.abs() % AppGradients.palette.length];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 42,
              height: 42,
              child: imageUrl.isEmpty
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
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            fontFamilyFallback: ['NotoSans'],
                          ),
                        ),
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: imageUrl,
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
            child: MarqueeText(
              name,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
                fontFamilyFallback: ['NotoSans'],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(AppSpec.pillRadius),
            ),
            child: Text(
              '$malas ${tr('malas_unit')}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
                fontFamilyFallback: ['NotoSans'],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
