import 'package:cloud_firestore/cloud_firestore.dart';

import 'dex_entry.dart';

/// How an encounter ended.
enum EncounterOutcome {
  seen,
  fought,
  caught,
  fled,
  befriended;

  static EncounterOutcome parse(String? s) =>
      values.firstWhere((v) => v.name == s, orElse: () => seen);
}

/// One entry in the DM's session log.
class Encounter {
  const Encounter({
    required this.id,
    required this.at,
    this.place = '',
    this.speciesKeys = const [],
    this.outcome = EncounterOutcome.seen,
    this.notes = '',
    this.audience = Audience.all,
  });

  /// Empty for an encounter that isn't saved yet.
  final String id;

  /// In-world session date as the DM picked it.
  final DateTime at;
  final String place;
  final List<String> speciesKeys;
  final EncounterOutcome outcome;
  final String notes;
  final List<String> audience;

  factory Encounter.fromJson(String id, Map<String, dynamic> json) => Encounter(
    id: id,
    at: (json['at'] as Timestamp?)?.toDate() ?? DateTime(2000),
    place: json['place'] as String? ?? '',
    speciesKeys: [...?(json['speciesKeys'] as List?)?.cast<String>()],
    outcome: EncounterOutcome.parse(json['outcome'] as String?),
    notes: json['notes'] as String? ?? '',
    audience: Audience.parse(json['audience']),
  );

  Map<String, dynamic> toJson() => {
    'at': Timestamp.fromDate(at),
    'place': place.trim(),
    'speciesKeys': speciesKeys,
    'outcome': outcome.name,
    'notes': notes.trim(),
    'audience': audience,
  };
}

/// One Pokémon owned by a trainer (`campaigns/{cid}/team/{id}`).
class PartyPokemon {
  const PartyPokemon({
    required this.id,
    required this.ownerUid,
    required this.speciesKey,
    this.formId,
    this.nickname = '',
    this.level = 1,
    this.hp,
    this.maxHp,
    this.shiny = false,
    this.heldItem,
    this.moves = const [],
    this.notes = '',
    this.isLegacy = false,
  });

  static const maxLevel = 20;

  /// What a Pokémon normally knows. Only a hint: some abilities allow more.
  static const usualMoves = 4;

  final String id;
  final String ownerUid;
  final String speciesKey;

  /// Stat block id (regional or alternate form); null = the default form.
  final String? formId;
  final String nickname;
  final int level;

  /// Current and maximum hit points; null when nobody tracks them.
  final int? hp;
  final int? maxHp;
  final bool shiny;
  final String? heldItem;
  final List<String> moves;
  final String notes;

  /// Saved by an app version from before the 5e data, with free-text moves
  /// and any level. The next change rewrites it in today's format.
  final bool isLegacy;

  factory PartyPokemon.fromJson(String id, Map<String, dynamic> json) {
    final moves = json['moves'];
    final level = (json['level'] as num?)?.toInt();
    return PartyPokemon(
      id: id,
      ownerUid: json['ownerUid'] as String,
      speciesKey: json['speciesKey'] as String,
      formId: json['formId'] as String?,
      nickname: json['nickname'] as String? ?? '',
      level: (level ?? 1).clamp(1, maxLevel),
      hp: (json['hp'] as num?)?.toInt(),
      maxHp: (json['maxHp'] as num?)?.toInt(),
      shiny: json['shiny'] as bool? ?? false,
      heldItem: json['heldItem'] as String?,
      moves: moves is List ? moves.cast<String>().toList() : const [],
      // Keep what no longer fits: typed-in moves and levels above the cap.
      notes: [
        if (json['notes'] case final String notes when notes.isNotEmpty) notes,
        if (moves is String && moves.isNotEmpty) moves,
        if (level != null && level > maxLevel) 'Level $level',
      ].join('\n'),
      isLegacy:
          moves is! List || level == null || level < 1 || level > maxLevel,
    );
  }

  Map<String, dynamic> toJson() => {
    'ownerUid': ownerUid,
    'speciesKey': speciesKey,
    'formId': formId,
    'nickname': nickname,
    'level': level,
    'hp': hp,
    'maxHp': maxHp,
    'shiny': shiny,
    'heldItem': heldItem,
    'moves': moves,
    'notes': notes,
  };

  /// [hp] changed by [delta], within what's possible.
  int hpAfter(int delta) => ((hp ?? 0) + delta).clamp(0, maxHp ?? 9999);

  /// The fields to save for a new maximum; null stops tracking hit points.
  Map<String, Object?> maxHpFields(int? max) => {
    'maxHp': max,
    'hp': max == null ? null : (hp ?? max).clamp(0, max),
  };
}
