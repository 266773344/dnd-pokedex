// Fetches the Pokémon 5e reference data (items, moves, TMs, stat blocks) from
// poke5e.app and writes the bundled assets used by the app:
//
//   dart run tool/fetch_poke5e.dart
//
// poke5e.app has German names, but its rules text is English. The German item
// texts live in tool/poke5e_items_de.json and are merged in here, so edit that
// file (not the generated asset) to change a translation. Items that are new
// on poke5e.app are listed at the end and stay English until translated.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

const _base = 'https://poke5e.app';
const _srd = 'srd/v1/2018';

/// Damage dice per class at level 1 / 5 / 10 / 17.
const _damageClasses = {
  '0': ['1d4', '1d6', '1d8', '1d10'],
  '10': ['1d4', '1d6', '1d8', '2d6'],
  '20': ['1d4', '2d4', '1d12', '4d4'],
  '30': ['1d6', '1d10', '2d8', '5d4'],
  '40': ['1d6', '1d12', '2d8', '4d6'],
  '50': ['1d8', '2d6', '4d4', '3d10'],
  '60': ['1d10', '2d8', '5d4', '4d8'],
  '70': ['1d12', '2d8', '2d12', '6d6'],
  '80': ['2d6', '2d8', '4d6', '6d6'],
  '90': ['2d8', '2d10', '3d10', '4d12'],
  '100': ['4d4', '2d12', '4d8', '8d6'],
  '110': ['3d6', '3d8', '6d6', '7d8'],
  '120': ['2d10', '3d8', '4d10', '7d8'],
  '130': ['5d4', '3d10', '5d8', '8d8'],
  '140': ['2d12', '3d10', '7d6', '8d8'],
  '150': ['3d8', '5d6', '4d12', '8d8'],
  '160': ['4d6', '5d6', '6d8', '6d12'],
  '180': ['3d10', '6d6', '8d6', '7d12'],
  '200': ['5d6', '4d10', '6d10', '8d12'],
};

typedef Json = Map<String, dynamic>;

Future<Map<String, Json>> _load(String kind, {String lang = ''}) async {
  final url = '$_base$lang/$_srd/$kind.json';
  final res = await http.get(Uri.parse(url));
  if (res.statusCode != 200) {
    throw HttpException('HTTP ${res.statusCode} for $url');
  }
  final values = (jsonDecode(utf8.decode(res.bodyBytes)) as Json)['values'];
  return {for (final v in (values as List).cast<Json>()) '${v['id']}': v};
}

/// One entry per line keeps diffs readable without bloating the asset.
Future<void> _write(String name, List<Json> rows) async {
  final file = File('assets/data/$name.json');
  await file.writeAsString('[\n${rows.map(jsonEncode).join(',\n')}\n]\n');
  stdout.writeln('${file.path}: ${rows.length}');
}

Json _names(Json en, Json de, [String? override]) => {
  'de': override ?? de['name'],
  'en': en['name'],
};

String? _feet(Object? range) {
  if (range is! Json) return null;
  return '${range['value']}';
}

Json _move(Json en, Json de) {
  final dice = en['dice'] as Json?;
  final range = en['range'] as Json;
  final shape = en['shape'] as Json?;
  final duration = en['duration'] as Json;
  final reach = _feet(range['reach']);
  return {
    'id': en['id'],
    'names': _names(en, de),
    'type': en['type'],
    'power': en['power'] is List ? en['power'] : [en['power']],
    'time': (en['time'] as Json)['unit'],
    'pp': en['pp'],
    'duration': {
      'unit': duration['unit'],
      'value': ?duration['value'],
      if (duration['concentration'] == true) 'concentration': true,
    },
    'range': {
      'type': range['type'],
      if (range['value'] ?? reach case final v?) 'feet': int.parse('$v'),
    },
    if (shape != null) 'shape': {'type': shape['type'], 'feet': shape['value']},
    if (dice != null)
      'dice': {
        'tiers': dice['tiers'] ?? _damageClasses[dice['class']]!,
        'modifier': dice['modifier'],
        'type': dice['type'],
      },
    'attack': ?(en['attack'] as Json?)?['scope'],
    'save': ?(en['save'] as Json?)?['attribute'],
    'description': en['description'],
    'higherLevels': ?en['higherLevels'],
    if (en['table'] case final Json t)
      'table': {'headers': t['headers'], 'rows': t['rows']},
  };
}

/// Regional forms aren't translated on poke5e.app ("Alolan Vulpix").
const _regionalPrefixes = {
  'Alolan': 'Alola',
  'Galarian': 'Galar',
  'Hisuian': 'Hisui',
  'Paldean': 'Paldea',
};

/// English → German names of all species, used to translate form names.
Map<String, String> _speciesNames() {
  final species =
      jsonDecode(File('assets/data/species.json').readAsStringSync()) as List;
  return {
    for (final s in species.cast<Json>())
      if (s['names'] case {'en': final String en, 'de': final String de})
        en: de,
  };
}

String _germanFormName(Json en, Json de, Map<String, String> species) {
  final name = en['name'] as String;
  final given = de['name'] as String;
  if (given != name) return given;
  if (species[name] case final exact?) return exact;
  for (final MapEntry(:key, :value) in _regionalPrefixes.entries) {
    if (!name.startsWith('$key ')) continue;
    final rest = name.substring(key.length + 1);
    final base = rest.split(' (').first;
    return '$value-${rest.replaceFirst(base, species[base] ?? base)}';
  }
  // "Rotom Heat", "Dusk Mane Necrozma": translate just the species.
  final match = species.keys
      .where((s) => RegExp('(^| )${RegExp.escape(s)}( |\$)').hasMatch(name))
      .fold<String?>(null, (a, b) => a == null || b.length > a.length ? b : a);
  return match == null ? name : name.replaceFirst(match, species[match]!);
}

Json _statBlock(Json en, Json de, Map<String, String> species) => {
  'id': en['id'],
  'number': en['number'],
  'names': _names(en, de, _germanFormName(en, de, species)),
  for (final k in [
    'type',
    'size',
    'sr',
    'minLevel',
    'eggGroup',
    'ac',
    'hp',
    'hitDice',
    'speed',
    'attributes',
    'skills',
    'savingThrows',
    'senses',
    'abilities',
    'moves',
  ])
    k: en[k],
  // Nearly all pictures follow `/assets/pokemon/<id>/main-shiny.png`.
  if (en['media'] case final Json media
      when media['mainShiny'] != '/assets/pokemon/${en['id']}/main-shiny.png')
    'shinyArtwork': media['mainShiny'] ?? media['main'],
};

Future<void> main() async {
  final kinds = ['items', 'moves', 'tms', 'pokemon', 'abilities'];
  final en = Map.fromIterables(kinds, await Future.wait(kinds.map(_load)));
  final de = Map.fromIterables(
    kinds,
    await Future.wait(kinds.map((k) => _load(k, lang: '/de'))),
  );
  Json german(String kind, String id) => de[kind]![id] ?? en[kind]![id]!;

  final itemsDe = (jsonDecode(
    await File('tool/poke5e_items_de.json').readAsString(),
  ) as Json).cast<String, Json>();
  final untranslated = <String>[];
  await _write('items', [
    // TMs are derived from tms.json at runtime.
    for (final MapEntry(key: id, value: item) in en['items']!.entries)
      if (item['type'] != 'TM')
        {
          'id': id,
          'names': _names(
            item,
            german('items', id),
            itemsDe[id]?['name'] as String?,
          ),
          'category': item['type'],
          'cost': ?item['cost'],
          'texts': {
            'de': ?(itemsDe[id]?['description'] ?? untranslated.addAndNull(id)),
            'en': item['description'],
          },
          'sprite': ?(item['media'] as Json?)?['sprite'],
        },
  ]);

  await _write('moves', [
    for (final MapEntry(key: id, value: m) in en['moves']!.entries)
      _move(m, german('moves', id)),
  ]);

  await _write('tms', [
    for (final t in en['tms']!.values)
      {'id': t['id'], 'cost': ?t['cost'], 'move': t['move']},
  ]);

  await _write('abilities5e', [
    for (final MapEntry(key: id, value: a) in en['abilities']!.entries)
      {
        'id': id,
        'names': _names(a, german('abilities', id)),
        'description': a['description'],
      },
  ]);

  final species = _speciesNames();
  await _write('statblocks', [
    for (final MapEntry(key: id, value: p) in en['pokemon']!.entries)
      // Number 0 marks poke5e.app's own unofficial Pokémon.
      if ((p['number'] as int) > 0)
        _statBlock(p, german('pokemon', id), species),
  ]);

  if (untranslated.isNotEmpty) {
    stdout.writeln('No German text for: ${untranslated.join(', ')}');
  }
}

extension on List<String> {
  String? addAndNull(String id) {
    add(id);
    return null;
  }
}
