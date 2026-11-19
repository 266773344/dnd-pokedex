import 'localized.dart';

class PokeType {
  const PokeType({
    required this.id,
    required this.names,
    required this.doubleTo,
    required this.halfTo,
    required this.zeroTo,
  });

  final String id;
  final LocalizedText names;

  /// Defending types this type deals 2×, ½× and 0× damage to.
  final Set<String> doubleTo;
  final Set<String> halfTo;
  final Set<String> zeroTo;

  String name(String lang) => names.resolve(lang) ?? id;

  factory PokeType.fromJson(Map<String, dynamic> json) => PokeType(
    id: json['id'] as String,
    names: LocalizedText.fromJson(json['names'] as Map<String, dynamic>?),
    doubleTo: (json['double'] as List).cast<String>().toSet(),
    halfTo: (json['half'] as List).cast<String>().toSet(),
    zeroTo: (json['zero'] as List).cast<String>().toSet(),
  );
}

/// Type-effectiveness lookups.
class TypeChart {
  TypeChart(List<PokeType> types)
    : types = List.unmodifiable(types),
      _byId = {for (final t in types) t.id: t};

  final List<PokeType> types;
  final Map<String, PokeType> _byId;

  PokeType? operator [](String id) => _byId[id];

  /// Damage multiplier of an [attacking] type hitting a single [defending] type.
  double multiplier(String attacking, String defending) {
    final a = _byId[attacking];
    if (a == null) return 1;
    if (a.zeroTo.contains(defending)) return 0;
    if (a.doubleTo.contains(defending)) return 2;
    if (a.halfTo.contains(defending)) return 0.5;
    return 1;
  }

  /// Multiplier against a Pokémon with one or two [defending] types.
  double against(String attacking, Iterable<String> defending) =>
      defending.fold(1.0, (m, d) => m * multiplier(attacking, d));

  /// For every attacking type, the multiplier against [defending].
  Map<String, double> defensiveProfile(Iterable<String> defending) => {
    for (final t in types) t.id: against(t.id, defending),
  };
}
