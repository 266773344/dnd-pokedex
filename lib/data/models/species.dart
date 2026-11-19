import 'localized.dart';

class SpeciesAbility {
  const SpeciesAbility({required this.id, required this.hidden});

  final String id;
  final bool hidden;

  factory SpeciesAbility.fromJson(Map<String, dynamic> json) =>
      SpeciesAbility(id: json['id'] as String, hidden: json['hidden'] as bool);

  Map<String, dynamic> toJson() => {'id': id, 'hidden': hidden};
}

/// One Pokémon species, either from the bundled mainline catalog or a custom
/// one created by the DM.
class Species {
  const Species({
    required this.key,
    required this.number,
    required this.names,
    required this.genus,
    required this.flavor,
    required this.types,
    required this.heightDm,
    required this.weightHg,
    required this.genderRate,
    this.generation,
    this.legendary = false,
    this.mythical = false,
    this.abilities = const [],
    this.stats = const {},
    this.isCustom = false,
    this.imageUrl,
    this.legacyCry = false,
  });

  /// Stable identifier used for syncing: the dex number as a string for
  /// mainline species, `custom-<id>` for custom ones.
  final String key;

  /// Number shown in the dex. Custom species may reuse or invent numbers.
  final int number;
  final LocalizedText names;
  final LocalizedText genus;
  final LocalizedText flavor;
  final List<String> types;

  /// Height in decimetres and weight in hectograms (PokeAPI units).
  final int heightDm;
  final int weightHg;

  /// -1 = genderless, otherwise the chance of being female in eighths.
  final int genderRate;
  final int? generation;
  final bool legendary;
  final bool mythical;
  final List<SpeciesAbility> abilities;
  final Map<String, int> stats;
  final bool isCustom;
  final String? imageUrl;

  /// Whether an original (Gen 1–5) cry exists besides the modern one.
  final bool legacyCry;

  String name(String lang) => names.resolve(lang) ?? '#$number';

  double get heightM => heightDm / 10;
  double get weightKg => weightHg / 10;
  bool get genderless => genderRate < 0;
  double get femaleRatio => genderless ? 0 : genderRate / 8;

  String get artworkUrl =>
      imageUrl ??
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/'
          'pokemon/other/official-artwork/$number.png';

  static const _criesBase =
      'https://raw.githubusercontent.com/PokeAPI/cries/main/cries/pokemon';

  /// Modern cry (all mainline species). Null for custom species.
  String? get cryUrl => isCustom ? null : '$_criesBase/latest/$number.ogg';

  /// Original Gen 1–5 cry, if any.
  String? get legacyCryUrl =>
      isCustom || !legacyCry ? null : '$_criesBase/legacy/$number.ogg';

  factory Species.fromCatalogJson(Map<String, dynamic> json) {
    final id = json['id'] as int;
    return Species(
      key: '$id',
      number: id,
      names: LocalizedText.fromJson(json['names'] as Map<String, dynamic>?),
      genus: LocalizedText.fromJson(json['genus'] as Map<String, dynamic>?),
      flavor: LocalizedText.fromJson(json['flavor'] as Map<String, dynamic>?),
      types: (json['types'] as List).cast<String>(),
      heightDm: json['heightDm'] as int,
      weightHg: json['weightHg'] as int,
      genderRate: json['genderRate'] as int,
      generation: json['generation'] as int?,
      legendary: json['legendary'] as bool? ?? false,
      mythical: json['mythical'] as bool? ?? false,
      abilities: [
        for (final a in json['abilities'] as List? ?? const [])
          SpeciesAbility.fromJson(a as Map<String, dynamic>),
      ],
      legacyCry: json['legacyCry'] as bool? ?? false,
      stats: (json['stats'] as Map<String, dynamic>? ?? const {}).map(
        (k, v) => MapEntry(k, v as int),
      ),
    );
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final asNumber = int.tryParse(q.replaceFirst('#', ''));
    if (asNumber != null) return number == asNumber;
    return names.values.values.any((n) => n.toLowerCase().contains(q));
  }
}
