import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/localized.dart';
import '../models/poke_type.dart';
import '../models/species.dart';

/// The bundled, read-only mainline catalog (species, types, abilities).
class Catalog {
  Catalog({
    required this.species,
    required this.typeChart,
    required this.abilities,
  }) : _byKey = {for (final s in species) s.key: s};

  final List<Species> species;
  final TypeChart typeChart;
  final Map<String, LocalizedText> abilities;
  final Map<String, Species> _byKey;

  Species? byKey(String key) => _byKey[key];

  /// This catalog with [custom] species appended (after the mainline ones).
  Catalog withCustom(List<Species> custom) => custom.isEmpty
      ? this
      : Catalog(
          species: [...species.where((s) => !s.isCustom), ...custom],
          typeChart: typeChart,
          abilities: abilities,
        );

  String abilityName(String id, String lang) =>
      abilities[id]?.resolve(lang) ?? id;

  static Future<Catalog> load(AssetBundle bundle) async {
    final results = await Future.wait([
      bundle.loadString('assets/data/species.json'),
      bundle.loadString('assets/data/types.json'),
      bundle.loadString('assets/data/abilities.json'),
    ]);
    final species = [
      for (final s in jsonDecode(results[0]) as List)
        Species.fromCatalogJson(s as Map<String, dynamic>),
    ];
    final types = [
      for (final t in jsonDecode(results[1]) as List)
        PokeType.fromJson(t as Map<String, dynamic>),
    ];
    final abilities = {
      for (final e in (jsonDecode(results[2]) as Map<String, dynamic>).entries)
        e.key: LocalizedText.fromJson(
          (e.value as Map<String, dynamic>)['names'] as Map<String, dynamic>,
        ),
    };
    return Catalog(
      species: species,
      typeChart: TypeChart(types),
      abilities: abilities,
    );
  }
}

final catalogProvider = FutureProvider<Catalog>(
  (ref) => Catalog.load(rootBundle),
);
