import 'dart:convert';

import '../services/analytics_service.dart';
import '../services/locale_service.dart';

class Shloka {
  final Map<String, String> title;
  final Map<String, String> description;
  final Map<String, String> text;
  const Shloka({
    this.title = const {},
    this.description = const {},
    this.text = const {},
  });

  String _resolve(Map<String, String> m, String lang) {
    final v = m[lang] ?? m['en'];
    if (v != null && v.isNotEmpty) return v;
    if (m.isNotEmpty) return m.values.first;
    return '';
  }

  String titleFor(String lang) => _resolve(title, lang);
  String descriptionFor(String lang) => _resolve(description, lang);
  String textFor(String lang) => _resolve(text, lang);
}

class God {
  final String key;
  final String imageUrl;
  final Map<String, String> names;
  final List<Shloka> shlokas;
  const God(
    this.key, [
    this.imageUrl = '',
    this.names = const {},
    this.shlokas = const [],
  ]);

  String nameFor(String lang) {
    final fromRemote = names[lang] ?? names['en'];
    if (fromRemote != null && fromRemote.isNotEmpty) return fromRemote;
    if (names.isNotEmpty) return names.values.first;
    return tr(key);
  }

  /// Text of the shloka at [index], clamped to the available range.
  /// Empty string if this god has no shlokas at all.
  String shlokaTextAt(int index, String lang) {
    if (shlokas.isEmpty) return '';
    return shlokas[index.clamp(0, shlokas.length - 1)].textFor(lang);
  }
}

const List<God> kDefaultGods = [
  God('god_ganesh'),
  God('god_shiva'),
  God('god_vishnu'),
  God('god_krishna'),
  God('god_rama'),
  God('god_hanuman'),
  God('god_durga'),
  God('god_lakshmi'),
  God('god_saraswati'),
  God('god_kali'),
  God('god_radha'),
];

Map<String, String> _langMap(dynamic raw) {
  final out = <String, String>{};
  if (raw is Map) {
    for (final e in raw.entries) {
      final v = e.value.toString().trim();
      if (v.isNotEmpty) out[e.key.toString().trim()] = v;
    }
  }
  return out;
}

List<Shloka> _parseShlokas(dynamic raw) {
  if (raw is List) {
    return raw
        .whereType<Map>()
        .map((m) => Shloka(
              title: _langMap(m['title']),
              description: _langMap(m['description']),
              text: _langMap(m['text']),
            ))
        .where((s) => s.text.isNotEmpty)
        .toList(growable: false);
  }
  // Back-compat: a single lang->text map under the old "shloka" key.
  final legacy = _langMap(raw);
  if (legacy.isNotEmpty) return [Shloka(text: legacy)];
  return const [];
}

String? _lastRaw;
List<God>? _lastParsed;

/// Parses `gods_json` into [God]s. Memoized on the raw string — the
/// same Remote Config value is re-read on every rebuild (every bead
/// tap re-triggers the counter screen's ValueListenableBuilder), so
/// caching avoids re-decoding JSON and re-allocating ~11 God/Shloka
/// trees dozens of times a second for no reason. Only a genuinely new
/// string (an actual Remote Config update) re-parses.
List<God> parseGods(String raw) {
  if (raw == _lastRaw && _lastParsed != null) return _lastParsed!;
  if (raw.trim().isEmpty) {
    _lastRaw = raw;
    return _lastParsed = kDefaultGods;
  }
  try {
    final list = json.decode(raw) as List;
    final gods = list
        .whereType<Map>()
        .map((m) => God(
              (m['key'] ?? '').toString().trim(),
              (m['image'] ?? m['url'] ?? '').toString().trim(),
              _langMap(m['name']),
              _parseShlokas(m['shlokas'] ?? m['shloka']),
            ))
        .where((g) => g.key.isNotEmpty)
        .toList(growable: false);
    _lastRaw = raw;
    return _lastParsed = gods.isEmpty ? kDefaultGods : gods;
  } catch (e, s) {
    AppLog.error(e, s, reason: 'gods_json parse failed');
    _lastRaw = raw;
    return _lastParsed = kDefaultGods;
  }
}
