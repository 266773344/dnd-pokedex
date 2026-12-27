/// German and English labels for the fixed vocabulary of the 5e data.
library;

const _de = {
  // Attributes
  'str': 'STÄ', 'dex': 'GES', 'con': 'KON', //
  'int': 'INT', 'wis': 'WEI', 'cha': 'CHA',
  // Skills
  'athletics': 'Athletik',
  'acrobatics': 'Akrobatik',
  'sleight of hand': 'Fingerfertigkeit',
  'stealth': 'Heimlichkeit',
  'arcana': 'Arkane Kunde',
  'history': 'Geschichte',
  'investigation': 'Nachforschungen',
  'nature': 'Naturkunde',
  'religion': 'Religion',
  'animal handling': 'Mit Tieren umgehen',
  'insight': 'Motiv erkennen',
  'medicine': 'Heilkunde',
  'perception': 'Wahrnehmung',
  'survival': 'Überlebenskunst',
  'deception': 'Täuschen',
  'intimidation': 'Einschüchtern',
  'performance': 'Auftreten',
  'persuasion': 'Überzeugen',
  // Sizes
  'tiny': 'Winzig',
  'small': 'Klein',
  'medium': 'Mittelgroß',
  'large': 'Groß',
  'huge': 'Riesig',
  'gargantuan': 'Gigantisch',
  // Movement
  'walking': 'Laufen',
  'flying': 'Fliegen',
  'swimming': 'Schwimmen',
  'climbing': 'Klettern',
  'burrowing': 'Graben',
  'hover': 'Schweben',
  // Senses
  'darkvision': 'Dunkelsicht',
  'tremorsense': 'Erschütterungssinn',
  'blindsight': 'Blindsicht',
  'truesight': 'Wahrer Blick',
  // Egg groups
  'monster': 'Monster',
  'grass': 'Pflanze',
  'dragon': 'Drache',
  'water 1': 'Wasser 1',
  'water 2': 'Wasser 2',
  'water 3': 'Wasser 3',
  'bug': 'Käfer',
  'field': 'Feld',
  'fairy': 'Fee',
  'human-like': 'Humanotyp',
  'mineral': 'Mineral',
  'gender unknown': 'Geschlecht unbekannt',
  'amorphous': 'Amorph',
  'ditto': 'Ditto',
  'undiscovered': 'Unbekannt',
  // Move time, duration, range, area, attack
  'action': 'Aktion',
  'bonus action': 'Bonusaktion',
  'reaction': 'Reaktion',
  'instantaneous': 'Sofort',
  'varies': 'Variiert',
  'melee': 'Nahkampf',
  'ranged': 'Fernkampf',
  'self': 'Selbst',
  'cone': 'Kegel',
  'line': 'Linie',
  'emanation': 'Ausstrahlung',
  'sphere': 'Sphäre',
  'cube': 'Würfel',
  'cylinder': 'Zylinder',
  // Special move types
  'typeless': 'Typlos',
  'stellar': 'Stellar',
};

const _itemCategories = {
  'pokeball': ('Bälle', 'Balls'),
  'medicine': ('Medizin', 'Medicine'),
  'evolution': ('Entwicklung', 'Evolution'),
  'berry': ('Beeren', 'Berries'),
  'held item': ('Getragene Items', 'Held items'),
  'trainer gear': ('Trainer-Ausrüstung', 'Trainer gear'),
  'TM': ('TMs', 'TMs'),
};

String itemCategoryLabel(String category, String lang) =>
    switch (_itemCategories[category]) {
      (final de, final en) => lang == 'de' ? de : en,
      null => category,
    };

const _attributes = {'str', 'dex', 'con', 'int', 'wis', 'cha'};

/// Label of a value such as `sleight of hand` or `bonus action`.
String srdLabel(String key, String lang) {
  if (lang == 'de') return _de[key] ?? key;
  if (_attributes.contains(key)) return key.toUpperCase();
  return key.isEmpty ? key : key[0].toUpperCase() + key.substring(1);
}

/// The flying egg group is called differently than the flying speed.
String eggGroupLabel(String key, String lang) =>
    lang == 'de' && key == 'flying' ? 'Flug' : srdLabel(key, lang);

/// `30 ft (9 m)`; the German D&D rules convert 5 ft to 1.5 m.
String feetLabel(int feet, String lang) {
  if (lang != 'de') return '$feet ft';
  final metres = feet * 0.3;
  final text = metres == metres.roundToDouble()
      ? metres.toStringAsFixed(0)
      : metres.toStringAsFixed(1).replaceAll('.', ',');
  return '$feet ft ($text m)';
}

String durationLabel(
  String unit,
  int? value,
  String lang, {
  bool concentration = false,
}) {
  final n = value ?? 1;
  final base = switch (unit) {
    'minute' =>
      lang == 'de'
          ? '$n ${n == 1 ? 'Minute' : 'Minuten'}'
          : '$n ${n == 1 ? 'minute' : 'minutes'}',
    'hour' =>
      lang == 'de'
          ? '$n ${n == 1 ? 'Stunde' : 'Stunden'}'
          : '$n ${n == 1 ? 'hour' : 'hours'}',
    'round' =>
      lang == 'de'
          ? '$n ${n == 1 ? 'Runde' : 'Runden'}'
          : '$n ${n == 1 ? 'round' : 'rounds'}',
    _ => srdLabel(unit, lang),
  };
  if (!concentration) return base;
  return '$base, ${lang == 'de' ? 'Konzentration' : 'concentration'}';
}

String pokedollars(int cost, String lang) {
  final digits = '$cost'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]}${lang == 'de' ? '.' : ','}',
  );
  return lang == 'de' ? '$digits ₽' : '₽$digits';
}
