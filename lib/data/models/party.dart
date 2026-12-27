/// One Pokémon owned by a trainer (`campaigns/{cid}/pokemon/{id}`).
class PartyPokemon {
  const PartyPokemon({
    required this.id,
    required this.ownerUid,
    required this.speciesKey,
    this.formId,
    this.nickname = '',
    this.level = 1,
    this.shiny = false,
    this.heldItem,
    this.moves = const [],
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
  final bool shiny;
  final String? heldItem;
  final List<String> moves;

  factory PartyPokemon.fromJson(String id, Map<String, dynamic> json) =>
      PartyPokemon(
        id: id,
        ownerUid: json['ownerUid'] as String,
        speciesKey: json['speciesKey'] as String,
        formId: json['formId'] as String?,
        nickname: json['nickname'] as String? ?? '',
        level: ((json['level'] as num?)?.toInt() ?? 1).clamp(1, maxLevel),
        shiny: json['shiny'] as bool? ?? false,
        heldItem: json['heldItem'] as String?,
        moves: [...?(json['moves'] as List?)?.cast<String>()],
      );

  Map<String, dynamic> toJson() => {
    'ownerUid': ownerUid,
    'speciesKey': speciesKey,
    'formId': formId,
    'nickname': nickname,
    'level': level,
    'shiny': shiny,
    'heldItem': heldItem,
    'moves': moves,
  };
}
