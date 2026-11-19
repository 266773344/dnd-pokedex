// Fetches the mainline Pokémon catalog from PokeAPI and writes the bundled
// assets used by the app. Run once (or whenever you want fresh data):
//
//   dart run tool/fetch_pokeapi.dart
//
// Responses are cached in .dart_tool/pokeapi_cache so re-runs are cheap and
// PokeAPI's fair-use policy is respected.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const _base = 'https://pokeapi.co/api/v2';
const _concurrency = 8;
final _cacheDir = Directory('.dart_tool/pokeapi_cache');
final _client = http.Client();

Future<Map<String, dynamic>> _get(String url) async {
  final key = url.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
  final file = File('${_cacheDir.path}/$key.json');
  if (await file.exists()) {
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }
  for (var attempt = 1; ; attempt++) {
    try {
      final res = await _client.get(Uri.parse(url));
      if (res.statusCode == 200) {
        await file.writeAsString(res.body);
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      throw HttpException('HTTP ${res.statusCode} for $url');
    } catch (e) {
      if (attempt >= 4) rethrow;
      await Future<void>.delayed(Duration(seconds: attempt * 2));
    }
  }
}

/// Runs [task] over [items] with limited parallelism, preserving order.
Future<List<R>> _pool<T, R>(List<T> items, Future<R> Function(T) task) async {
  final results = List<R?>.filled(items.length, null);
  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (next < items.length) {
      final i = next++;
      results[i] = await task(items[i]);
      done++;
      if (done % 50 == 0 || done == items.length) {
        stdout.write('\r  $done/${items.length}');
      }
    }
  }

  await Future.wait(List.generate(_concurrency, (_) => worker()));
  stdout.writeln();
  return results.cast<R>();
}

String? _localized(List<dynamic> entries, String lang, String field) {
  for (final e in entries) {
    if (e['language']['name'] == lang) return e[field] as String?;
  }
  return null;
}

/// Latest flavor text in [lang] (PokeAPI lists entries oldest → newest).
String? _flavor(List<dynamic> entries, String lang) {
  String? text;
  for (final e in entries) {
    if (e['language']['name'] == lang) text = e['flavor_text'] as String;
  }
  return text
      ?.replaceAll(RegExp(r'[\n\f\r­]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Map<String, String> _names(List<dynamic> names, String fallback) => {
  'de': _localized(names, 'de', 'name') ?? fallback,
  'en': _localized(names, 'en', 'name') ?? fallback,
};

Future<void> main() async {
  await _cacheDir.create(recursive: true);
  await Directory('assets/data').create(recursive: true);

  // ---- Types + effectiveness matrix -------------------------------------
  stdout.writeln('Fetching types…');
  final typeList = (await _get('$_base/type?limit=100'))['results'] as List;
  final types = <Map<String, dynamic>>[];
  for (final t in typeList) {
    final data = await _get(t['url'] as String);
    final name = data['name'] as String;
    if (name == 'unknown' || name == 'shadow' || name == 'stellar') continue;
    final rel = data['damage_relations'] as Map<String, dynamic>;
    List<String> n(String k) =>
        (rel[k] as List).map((e) => e['name'] as String).toList();
    types.add({
      'id': name,
      'names': _names(data['names'] as List, name),
      // Attacking with this type:
      'double': n('double_damage_to'),
      'half': n('half_damage_to'),
      'zero': n('no_damage_to'),
    });
  }

  // ---- Species + default form ---------------------------------------------
  final count = (await _get('$_base/pokemon-species?limit=1'))['count'] as int;
  stdout.writeln('Fetching $count species…');
  final ids = List.generate(count, (i) => i + 1);
  final abilityUrls = <String>{};

  final species = await _pool(ids, (id) async {
    final s = await _get('$_base/pokemon-species/$id');
    final defaultVariety = (s['varieties'] as List).firstWhere(
      (v) => v['is_default'] == true,
    );
    final p = await _get(defaultVariety['pokemon']['url'] as String);
    final abilities = <Map<String, dynamic>>[];
    for (final a in p['abilities'] as List) {
      abilityUrls.add(a['ability']['url'] as String);
      abilities.add({'id': a['ability']['name'], 'hidden': a['is_hidden']});
    }
    final stats = {
      for (final st in p['stats'] as List)
        st['stat']['name'] as String: st['base_stat'] as int,
    };
    return <String, dynamic>{
      'id': id,
      'names': _names(s['names'] as List, s['name'] as String),
      'genus': {
        'de': _localized(s['genera'] as List, 'de', 'genus'),
        'en': _localized(s['genera'] as List, 'en', 'genus'),
      },
      'flavor': {
        'de': _flavor(s['flavor_text_entries'] as List, 'de'),
        'en': _flavor(s['flavor_text_entries'] as List, 'en'),
      },
      'types': [
        for (final t
            in (p['types'] as List)
              ..sort((a, b) => (a['slot'] as int).compareTo(b['slot'] as int)))
          t['type']['name'],
      ],
      'heightDm': p['height'],
      'weightHg': p['weight'],
      // -1 = genderless, otherwise female chance in eighths.
      'genderRate': s['gender_rate'],
      'generation': int.parse(
        (s['generation']['url'] as String).split('/').reversed.elementAt(1),
      ),
      'legendary': s['is_legendary'],
      'mythical': s['is_mythical'],
      'abilities': abilities,
      'stats': stats,
      'legacyCry': (p['cries'] as Map?)?['legacy'] != null,
    };
  });

  // ---- Ability names --------------------------------------------------------
  stdout.writeln('Fetching ${abilityUrls.length} abilities…');
  final abilityList = await _pool(abilityUrls.toList(), (url) async {
    final a = await _get(url);
    return <String, dynamic>{
      'id': a['name'],
      'names': _names(a['names'] as List, a['name'] as String),
      'flavor': {
        'de': _flavor(a['flavor_text_entries'] as List, 'de'),
        'en': _flavor(a['flavor_text_entries'] as List, 'en'),
      },
    };
  });

  const encoder = JsonEncoder.withIndent(null);
  await File('assets/data/types.json').writeAsString(encoder.convert(types));
  await File('assets/data/species.json')
      .writeAsString(encoder.convert(species));
  await File(
    'assets/data/abilities.json',
  ).writeAsString(encoder.convert({for (final a in abilityList) a['id']: a}));
  stdout.writeln(
    'Wrote ${species.length} species, ${types.length} types, '
    '${abilityList.length} abilities to assets/data/.',
  );
  _client.close();
}
