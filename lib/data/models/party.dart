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

/// A Pokémon in a player's team.
class TeamMon {
  const TeamMon({
    required this.id,
    required this.ownerUid,
    required this.speciesKey,
    this.nickname = '',
    this.level,
    this.hp,
    this.maxHp,
    this.moves = '',
    this.notes = '',
    this.createdAt,
  });

  /// Empty for one that isn't saved yet.
  final String id;
  final String ownerUid;
  final String speciesKey;
  final String nickname;
  final int? level;
  final int? hp;
  final int? maxHp;
  final String moves;
  final String notes;
  final DateTime? createdAt;

  factory TeamMon.fromJson(String id, Map<String, dynamic> json) => TeamMon(
    id: id,
    ownerUid: json['ownerUid'] as String,
    speciesKey: json['speciesKey'] as String,
    nickname: json['nickname'] as String? ?? '',
    level: (json['level'] as num?)?.toInt(),
    hp: (json['hp'] as num?)?.toInt(),
    maxHp: (json['maxHp'] as num?)?.toInt(),
    moves: json['moves'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toJson() => {
    'ownerUid': ownerUid,
    'speciesKey': speciesKey,
    'nickname': nickname.trim(),
    'level': level,
    'hp': hp,
    'maxHp': maxHp,
    'moves': moves.trim(),
    'notes': notes.trim(),
  };

  TeamMon withHp(int value) => TeamMon(
    id: id,
    ownerUid: ownerUid,
    speciesKey: speciesKey,
    nickname: nickname,
    level: level,
    hp: maxHp == null ? value.clamp(0, 9999) : value.clamp(0, maxHp!),
    maxHp: maxHp,
    moves: moves,
    notes: notes,
    createdAt: createdAt,
  );
}
