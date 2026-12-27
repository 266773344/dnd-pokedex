import 'localized.dart';

/// A region Pokémon come from: one of the mainline games' or a DM-made one.
class Region {
  const Region({required this.id, required this.names, this.isCustom = false});

  /// Lowercase English name for mainline regions, the document id for custom
  /// ones (`campaigns/{cid}/regions/{id}`).
  final String id;
  final LocalizedText names;
  final bool isCustom;

  String name(String lang) => names.resolve(lang) ?? id;

  factory Region.custom(String id, String name) =>
      Region(id: id, names: LocalizedText({'de': name}), isCustom: true);

  /// In release order, i.e. index + 1 is the generation (Hisui aside).
  static const mainline = [
    Region(id: 'kanto', names: LocalizedText({'de': 'Kanto'})),
    Region(id: 'johto', names: LocalizedText({'de': 'Johto'})),
    Region(id: 'hoenn', names: LocalizedText({'de': 'Hoenn'})),
    Region(id: 'sinnoh', names: LocalizedText({'de': 'Sinnoh'})),
    Region(id: 'unova', names: LocalizedText({'de': 'Einall', 'en': 'Unova'})),
    Region(id: 'kalos', names: LocalizedText({'de': 'Kalos'})),
    Region(id: 'alola', names: LocalizedText({'de': 'Alola'})),
    Region(id: 'galar', names: LocalizedText({'de': 'Galar'})),
    Region(id: 'hisui', names: LocalizedText({'de': 'Hisui'})),
    Region(id: 'paldea', names: LocalizedText({'de': 'Paldea'})),
  ];

  /// The home region of a mainline species.
  static String? ofMainline({required int number, required int? generation}) {
    // Added to generation 8 by Legends: Arceus.
    if (number >= 899 && number <= 905) return 'hisui';
    return switch (generation) {
      final g? when g >= 1 && g <= 8 => mainline[g - 1].id,
      9 => 'paldea',
      _ => null,
    };
  }
}
