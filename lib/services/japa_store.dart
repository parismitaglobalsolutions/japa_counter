import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'settings_service.dart';

/// Hive-backed japa persistence.
///
/// Two boxes:
///   - `japa_state`   → per-god bead position (`count_<god>`) + the
///     last-opened god (`_recent_god`). The strand resumes exactly
///     where the user left off, per deity.
///   - `japa_history` → one entry per day (`yyyy-MM-dd`) mapping god
///     key → completed malas that day. Only *completed* malas are
///     recorded; the in-progress count lives in `japa_state`.
class JapaStore {
  static const _stateBoxName = 'japa_state';
  static const _historyBoxName = 'japa_history';
  static const _kRecent = '_recent_god';

  static late Box<dynamic> _state;
  static late Box<dynamic> _history;

  static final ValueNotifier<String?> recentGod = ValueNotifier(null);

  /// Bumped on every history write so open views can refresh cheaply.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static Future<void> init() async {
    await Hive.initFlutter();
    _state = await Hive.openBox(_stateBoxName);
    _history = await Hive.openBox(_historyBoxName);
    recentGod.value = _state.get(_kRecent) as String?;
  }

  static String _dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String _countDayKey(String god) => 'count_day_$god';

  /// The in-progress bead count. When [SettingsService.resetDailyMala]
  /// is on, a count last touched on an earlier calendar day reads as 0
  /// — each new day starts a fresh mala regardless of where the user
  /// left off. Storage itself isn't touched until the next [setCount]
  /// (e.g. the first tap of the new day), so flipping the setting back
  /// off later doesn't lose anything.
  static int countFor(String god) {
    final raw = rawCountFor(god);
    if (raw == 0 || !SettingsService.resetDailyMala.value) return raw;
    final storedDay = _state.get(_countDayKey(god)) as String?;
    if (storedDay != null && storedDay != _dayKey(DateTime.now())) return 0;
    return raw;
  }

  /// The persisted bead count ignoring the daily-reset setting — used
  /// to tell whether a god has ever been engaged with (e.g. so the
  /// home screen's "Continue" row keeps showing the last-opened god
  /// even the day after a reset, instead of it vanishing and forcing
  /// the user to search again). For the actual bead position, use
  /// [countFor].
  static int rawCountFor(String god) => (_state.get('count_$god') as int?) ?? 0;

  static Future<void> setCount(String god, int count) async {
    await _state.put('count_$god', count);
    await _state.put(_countDayKey(god), _dayKey(DateTime.now()));
  }

  static String _shlokaIndexKey(String god) => 'shloka_idx_$god';

  /// The shloka the user picked for this god's current mala, or null if
  /// none has been chosen yet (or it was cleared — see [clearShlokaIndex]).
  static int? shlokaIndexFor(String god) =>
      _state.get(_shlokaIndexKey(god)) as int?;

  static Future<void> setShlokaIndex(String god, int index) =>
      _state.put(_shlokaIndexKey(god), index);

  /// Called on mala completion and on manual reset so the *next* fresh
  /// mala re-prompts the shloka picker instead of silently reusing an
  /// old choice.
  static Future<void> clearShlokaIndex(String god) =>
      _state.delete(_shlokaIndexKey(god));

  static Future<void> setRecent(String god) async {
    recentGod.value = god;
    await _state.put(_kRecent, god);
  }

  static int malasOnDay(String god, DateTime day) {
    final m = _history.get(_dayKey(day));
    if (m is Map) return (m[god] as num?)?.toInt() ?? 0;
    return 0;
  }

  static Future<void> recordMala(String god) async {
    final key = _dayKey(DateTime.now());
    final raw = _history.get(key);
    final map = <String, int>{};
    if (raw is Map) {
      for (final e in raw.entries) {
        map[e.key.toString()] = (e.value as num).toInt();
      }
    }
    map[god] = (map[god] ?? 0) + 1;
    await _history.put(key, map);
    revision.value++;
  }

  /// All days with at least one completed mala, newest first:
  /// (dayKey `yyyy-MM-dd`, {godKey: malas}).
  static List<MapEntry<String, Map<String, int>>> history() {
    final entries = <MapEntry<String, Map<String, int>>>[];
    for (final k in _history.keys) {
      final raw = _history.get(k);
      if (raw is Map && raw.isNotEmpty) {
        final map = <String, int>{};
        for (final e in raw.entries) {
          final v = (e.value as num).toInt();
          if (v > 0) map[e.key.toString()] = v;
        }
        if (map.isNotEmpty) entries.add(MapEntry(k.toString(), map));
      }
    }
    entries.sort((a, b) => b.key.compareTo(a.key));
    return entries;
  }
}
