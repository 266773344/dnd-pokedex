import 'dart:convert';
import 'dart:typed_data';

import 'cry_spec.dart';
import 'localized.dart';
import 'dex_region.dart';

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
    this.imageBytes,
    this.shinyBytes,
    this.crySpec,
    this.customRegion,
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

  /// Custom species: the DM's picture (PNG or JPEG).
  final Uint8List? imageBytes;

  /// Custom species: the DM's picture of the shiny variant.
  final Uint8List? shinyBytes;

  /// Custom species: the generated cry.
  final CrySpec? crySpec;

  /// Custom species: the [DexRegion.id] chosen by the DM.
  final String? customRegion;

  /// [DexRegion.id] of the region this species comes from.
  String? get region => isCustom
      ? customRegion
      : DexRegion.ofMainline(number: number, generation: generation);

  /// `#0025` for mainline species, `#C001` for custom ones.
  String get displayNumber => isCustom
      ? '#C${number.toString().padLeft(3, '0')}'
      : '#${number.toString().padLeft(4, '0')}';

  /// Custom species' document id (key without the `custom-` prefix).
  String? get customId => isCustom ? key.substring(customPrefix.length) : null;

  static const customPrefix = 'custom-';

  static bool isCustomKey(String key) => key.startsWith(customPrefix);

  String name(String lang) => names.resolve(lang) ?? displayNumber;

  double get heightM => heightDm / 10;
  double get weightKg => weightHg / 10;
  bool get genderless => genderRate < 0;
  double get femaleRatio => genderless ? 0 : genderRate / 8;

  /// Official artwork; null for custom species (they use [imageBytes]).
  String? get artworkUrl => isCustom
      ? imageUrl
      : 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/'
            'pokemon/other/official-artwork/$number.png';

  /// Official artwork of the shiny variant; null for custom species (they
  /// use [shinyBytes]).
  String? get shinyArtworkUrl => isCustom
      ? null
      : 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/'
            'pokemon/other/official-artwork/shiny/$number.png';

  bool get hasShiny => !isCustom || shinyBytes != null;

  static const criesBase =
      'https://raw.githubusercontent.com/PokeAPI/cries/main/cries/pokemon';

  static String modernCryUrl(int number) => '$criesBase/latest/$number.ogg';

  /// Modern cry (all mainline species). Null for custom species.
  String? get cryUrl => isCustom ? null : modernCryUrl(number);

  /// Original Gen 1–5 cry, if any.
  String? get legacyCryUrl =>
      isCustom || !legacyCry ? null : '$criesBase/legacy/$number.ogg';

  /// Every cry file this species may play (for offline prefetching).
  List<String> get allCryUrls => [
    ?cryUrl,
    ?legacyCryUrl,
    for (final b in crySpec?.bases ?? const <int>[]) modernCryUrl(b),
  ];

  /// A DM-made species from `campaigns/{cid}/customSpecies/{id}`.
  factory Species.fromCustomJson(String id, Map<String, dynamic> json) {
    final image = json['image'] as String?;
    final shiny = json['shinyImage'] as String?;
    final cry = json['cry'] as Map<String, dynamic>?;
    return Species(
      key: '$customPrefix$id',
      number: (json['number'] as num?)?.toInt() ?? 0,
      names: LocalizedText.fromJson(json['names'] as Map<String, dynamic>?),
      genus: LocalizedText.fromJson(json['genus'] as Map<String, dynamic>?),
      flavor: LocalizedText.fromJson(json['flavor'] as Map<String, dynamic>?),
      types: [...?(json['types'] as List?)?.cast<String>()],
      heightDm: (json['heightDm'] as num?)?.toInt() ?? 0,
      weightHg: (json['weightHg'] as num?)?.toInt() ?? 0,
      genderRate: (json['genderRate'] as num?)?.toInt() ?? -1,
      legendary: json['legendary'] as bool? ?? false,
      abilities: [
        for (final a in json['abilities'] as List? ?? const [])
          SpeciesAbility(id: a as String, hidden: false),
      ],
      stats: (json['stats'] as Map<String, dynamic>? ?? const {}).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      ),
      isCustom: true,
      imageBytes: image == null ? null : base64Decode(image),
      shinyBytes: shiny == null ? null : base64Decode(shiny),
      customRegion: json['region'] as String?,
      crySpec: cry == null ? null : CrySpec.fromJson(cry),
    );
  }

  /// Inverse of [Species.fromCustomJson] (without the id).
  Map<String, dynamic> toCustomJson() => {
    'number': number,
    'names': names.toJson(),
    'genus': genus.toJson(),
    'flavor': flavor.toJson(),
    'types': types,
    'heightDm': heightDm,
    'weightHg': weightHg,
    'genderRate': genderRate,
    'legendary': legendary,
    'abilities': [for (final a in abilities) a.id],
    'stats': stats,
    'image': imageBytes == null ? null : base64Encode(imageBytes!),
    'shinyImage': shinyBytes == null ? null : base64Encode(shinyBytes!),
    'region': customRegion,
    'cry': crySpec?.toJson(),
  };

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
