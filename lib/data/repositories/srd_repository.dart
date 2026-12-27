import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/localized.dart';
import '../models/species.dart';
import '../models/srd.dart';

/// The bundled Pokémon 5e rules data. Loaded on first use.
class SrdCatalog {
  SrdCatalog({
    required List<SrdItem> items,
    required this.moves,
    required this.tms,
    required this.abilities,
    required List<StatBlock> statBlocks,
  }) : _moves = {for (final m in moves) m.id: m},
       _tms = {for (final t in tms) t.number: t} {
    this.items = [...items, for (final t in tms) ?_tmItem(t)];
    _items = {for (final i in this.items) i.id: i};
    for (final b in statBlocks) {
      (_forms[b.number] ??= []).add(b);
    }
  }

  /// Everything a trainer can carry, including one entry per TM.
  late final List<SrdItem> items;
  final List<SrdMove> moves;
  final List<SrdTm> tms;
  final Map<String, SrdAbility> abilities;

  final Map<String, SrdMove> _moves;
  final Map<int, SrdTm> _tms;
  late final Map<String, SrdItem> _items;
  final _forms = <int, List<StatBlock>>{};

  SrdItem? item(String? id) => _items[id];
  SrdMove? move(String id) => _moves[id];
  SrdTm? tm(int number) => _tms[number];

  /// All forms of a mainline species, the default one first.
  List<StatBlock> formsOf(Species species) =>
      species.isCustom ? const [] : _forms[species.number] ?? const [];

  StatBlock? statBlock(Species species, [String? formId]) {
    final forms = formsOf(species);
    return forms.where((f) => f.id == formId).firstOrNull ?? forms.firstOrNull;
  }

  String abilityName(String id, String lang) =>
      abilities[id]?.names.resolve(lang) ?? id;

  SrdItem? _tmItem(SrdTm tm) {
    final move = _moves[tm.moveId];
    if (move == null) return null;
    return SrdItem(
      id: 'tm-${tm.number}',
      category: SrdItem.tmCategory,
      cost: tm.cost,
      names: LocalizedText({
        for (final l in const ['de', 'en']) l: '${tm.label} – ${move.name(l)}',
      }),
      texts: LocalizedText({
        'de': 'Bringt einem Pokémon die Attacke ${move.name('de')} bei.',
        'en': 'Teaches a Pokémon the move ${move.name('en')}.',
      }),
      sprite: '/assets/items/tm/${move.type}.png',
    );
  }

  static Future<SrdCatalog> load(AssetBundle bundle) async {
    Future<List<Map<String, dynamic>>> read(String name) async =>
        (jsonDecode(await bundle.loadString('assets/data/$name.json')) as List)
            .cast<Map<String, dynamic>>();
    final [items, moves, tms, abilities, blocks] = await Future.wait([
      read('items'),
      read('moves'),
      read('tms'),
      read('abilities5e'),
      read('statblocks'),
    ]);
    return SrdCatalog(
      items: [for (final i in items) SrdItem.fromJson(i)],
      moves: [for (final m in moves) SrdMove.fromJson(m)],
      tms: [for (final t in tms) SrdTm.fromJson(t)],
      abilities: {
        for (final a in abilities) a['id'] as String: SrdAbility.fromJson(a),
      },
      statBlocks: [for (final b in blocks) StatBlock.fromJson(b)],
    );
  }
}

final srdProvider = FutureProvider<SrdCatalog>(
  (ref) => SrdCatalog.load(rootBundle),
);
