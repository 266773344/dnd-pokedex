import 'localized.dart';

/// Pokémon 5e reference data, bundled from poke5e.app by
/// `tool/fetch_poke5e.dart`.
const poke5eBase = 'https://poke5e.app';

LocalizedText _text(Object? json) =>
    LocalizedText.fromJson(json as Map<String, dynamic>?);

List<String> _strings(Object? json) => [...?(json as List?)?.cast<String>()];

bool _matchesName(LocalizedText names, String query) {
  final q = query.trim().toLowerCase();
  return q.isEmpty ||
      names.values.values.any((n) => n.toLowerCase().contains(q));
}

class SrdItem {
  const SrdItem({
    required this.id,
    required this.names,
    required this.category,
    required this.texts,
    this.cost,
    this.sprite,
  });

  static const tmCategory = 'TM';

  final String id;
  final LocalizedText names;
  final String category;
  final LocalizedText texts;

  /// In Pokédollars; null when it isn't sold.
  final int? cost;
  final String? sprite;

  String name(String lang) => names.resolve(lang) ?? id;

  String? get spriteUrl => sprite == null ? null : '$poke5eBase$sprite';

  bool matches(String query) => _matchesName(names, query);

  factory SrdItem.fromJson(Map<String, dynamic> json) => SrdItem(
    id: json['id'] as String,
    names: _text(json['names']),
    category: json['category'] as String,
    texts: _text(json['texts']),
    cost: json['cost'] as int?,
    sprite: json['sprite'] as String?,
  );
}

class MoveDice {
  const MoveDice({
    required this.tiers,
    required this.modifier,
    required this.type,
  });

  /// Dice from level 1, 5, 10 and 17.
  static const tierLevels = [1, 5, 10, 17];

  final List<String> tiers;

  /// `0`, or a formula such as `MOVE` (the move power modifier).
  final String modifier;

  /// `damage`, `healing` or `reduction`.
  final String type;

  String at(int level) => _withModifier(
    tiers[tierLevels.lastIndexWhere((l) => l <= level).clamp(0, 3)],
  );

  /// Dice for [level], or all tiers without one.
  String format([int? level]) => level != null
      ? at(level)
      : _withModifier({...tiers}.length == 1 ? tiers.first : tiers.join('/'));

  String _withModifier(String dice) =>
      modifier == '0' ? dice : '$dice + $modifier';

  factory MoveDice.fromJson(Map<String, dynamic> json) => MoveDice(
    tiers: _strings(json['tiers']),
    modifier: json['modifier'] as String,
    type: json['type'] as String,
  );
}

class SrdMove {
  const SrdMove({
    required this.id,
    required this.names,
    required this.type,
    required this.power,
    required this.time,
    required this.pp,
    required this.duration,
    required this.durationValue,
    required this.concentration,
    required this.range,
    required this.rangeFeet,
    required this.shape,
    required this.shapeFeet,
    required this.dice,
    required this.attack,
    required this.save,
    required this.flavorDe,
    required this.description,
    required this.higherLevels,
    required this.tableHeaders,
    required this.tableRows,
  });

  final String id;
  final LocalizedText names;

  /// A Pokémon type, or `varies`, `typeless`, `stellar`.
  final String type;
  final List<String> power;
  final String time;
  final int pp;
  final String duration;
  final int? durationValue;
  final bool concentration;
  final String range;
  final int? rangeFeet;
  final String? shape;
  final int? shapeFeet;
  final MoveDice? dice;

  /// `melee` or `ranged` for moves with an attack roll.
  final String? attack;

  /// Attribute of the target's saving throw.
  final String? save;

  /// The games' official German description. Doesn't cover the 5e rules.
  final String? flavorDe;

  /// The 5e rules text, in English.
  final String description;
  final String? higherLevels;
  final List<String> tableHeaders;
  final List<List<String>> tableRows;

  String name(String lang) => names.resolve(lang) ?? id;

  bool matches(String query) => _matchesName(names, query);

  /// The (English) rules text with its placeholders filled in.
  String rulesText([int? level]) => description
      .replaceAll('{dice}', dice?.format(level) ?? '')
      .replaceAll('{type}', type)
      .replaceAll('{save}', '${save?.toUpperCase() ?? ''} saving throw')
      .replaceAll('{shape}', '${shapeFeet ?? ''}ft ${shape ?? ''}');

  factory SrdMove.fromJson(Map<String, dynamic> json) {
    final duration = json['duration'] as Map<String, dynamic>;
    final range = json['range'] as Map<String, dynamic>;
    final shape = json['shape'] as Map<String, dynamic>?;
    final dice = json['dice'] as Map<String, dynamic>?;
    final table = json['table'] as Map<String, dynamic>?;
    return SrdMove(
      id: json['id'] as String,
      names: _text(json['names']),
      type: json['type'] as String,
      power: _strings(json['power']),
      time: json['time'] as String,
      pp: json['pp'] as int,
      duration: duration['unit'] as String,
      durationValue: duration['value'] as int?,
      concentration: duration['concentration'] as bool? ?? false,
      range: range['type'] as String,
      rangeFeet: range['feet'] as int?,
      shape: shape?['type'] as String?,
      shapeFeet: shape?['feet'] as int?,
      dice: dice == null ? null : MoveDice.fromJson(dice),
      attack: json['attack'] as String?,
      save: json['save'] as String?,
      flavorDe: json['flavorDe'] as String?,
      description: json['description'] as String,
      higherLevels: json['higherLevels'] as String?,
      tableHeaders: _strings(table?['headers']),
      tableRows: [
        for (final row in table?['rows'] as List? ?? const []) _strings(row),
      ],
    );
  }
}

class SrdTm {
  const SrdTm({required this.number, required this.moveId, this.cost});

  final int number;
  final String moveId;
  final int? cost;

  String get label => 'TM ${number.toString().padLeft(3, '0')}';

  factory SrdTm.fromJson(Map<String, dynamic> json) => SrdTm(
    number: json['id'] as int,
    moveId: json['move'] as String,
    cost: json['cost'] as int?,
  );
}

class SrdAbility {
  const SrdAbility({required this.names, required this.description});

  final LocalizedText names;
  final String description;

  factory SrdAbility.fromJson(Map<String, dynamic> json) => SrdAbility(
    names: _text(json['names']),
    description: json['description'] as String,
  );
}

/// The D&D 5e values of one species or form.
class StatBlock {
  const StatBlock({
    required this.id,
    required this.number,
    required this.names,
    required this.types,
    required this.size,
    required this.sr,
    required this.minLevel,
    required this.eggGroups,
    required this.ac,
    required this.hp,
    required this.hitDice,
    required this.speed,
    required this.attributes,
    required this.skills,
    required this.savingThrows,
    required this.senses,
    required this.abilities,
    required this.levelMoves,
    required this.eggMoves,
    required this.tms,
    this.shinyArtwork,
  });

  static const attributeKeys = ['str', 'dex', 'con', 'int', 'wis', 'cha'];

  final String id;
  final int number;
  final LocalizedText names;
  final List<String> types;
  final String size;

  /// Species rating (the counterpart of a challenge rating).
  final num sr;
  final int minLevel;
  final List<String> eggGroups;
  final int ac;
  final int hp;
  final String hitDice;

  /// Feet per movement type / sense.
  final Map<String, int> speed;
  final Map<String, int> attributes;
  final List<String> skills;
  final List<String> savingThrows;
  final Map<String, int> senses;
  final List<({String id, bool hidden})> abilities;

  /// Move ids by the level they're learned at (1 = starting moves).
  final Map<int, List<String>> levelMoves;
  final List<String> eggMoves;
  final List<int> tms;

  /// Path or URL of the shiny picture if it's not in the usual place.
  final String? shinyArtwork;

  String name(String lang) => names.resolve(lang) ?? id;

  /// `1/2` rather than `0.5`.
  String get srLabel => switch (sr) {
    0.125 => '1/8',
    0.25 => '1/4',
    0.5 => '1/2',
    _ => '$sr',
  };

  static int modifier(int score) => ((score - 10) / 2).floor();

  String artworkUrl({bool shiny = false}) {
    final path = shiny
        ? shinyArtwork ?? '/assets/pokemon/$id/main-shiny.png'
        : '/assets/pokemon/$id/main.png';
    return Uri.parse(poke5eBase).resolve(path).toString();
  }

  factory StatBlock.fromJson(Map<String, dynamic> json) {
    Map<String, int> feet(String key) => {
      for (final s in (json[key] as List).cast<Map<String, dynamic>>())
        s['type'] as String: (s['value'] as num?)?.toInt() ?? 0,
    };
    final moves = json['moves'] as Map<String, dynamic>;
    return StatBlock(
      id: json['id'] as String,
      number: json['number'] as int,
      names: _text(json['names']),
      types: _strings(json['type']),
      size: json['size'] as String,
      sr: json['sr'] as num,
      minLevel: json['minLevel'] as int,
      eggGroups: _strings(json['eggGroup']),
      ac: json['ac'] as int,
      hp: json['hp'] as int,
      hitDice: json['hitDice'] as String,
      speed: feet('speed'),
      attributes: (json['attributes'] as Map<String, dynamic>)
          .cast<String, int>(),
      skills: _strings(json['skills']),
      savingThrows: _strings(json['savingThrows']),
      senses: feet('senses'),
      abilities: [
        for (final a in (json['abilities'] as List).cast<Map>())
          (id: a['id'] as String, hidden: a['hidden'] as bool),
      ],
      levelMoves: {
        for (final (key, level) in const [
          ('start', 1),
          ('level2', 2),
          ('level6', 6),
          ('level10', 10),
          ('level14', 14),
          ('level18', 18),
        ])
          if (moves[key] case final List list) level: _strings(list),
      },
      eggMoves: _strings(moves['egg']),
      tms: [...?(moves['tm'] as List?)?.cast<int>()],
      shinyArtwork: json['shinyArtwork'] as String?,
    );
  }
}
