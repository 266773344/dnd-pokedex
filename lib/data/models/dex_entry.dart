import 'package:cloud_firestore/cloud_firestore.dart';

/// How far the party has discovered a species. Absent entry = hidden.
enum DexLevel {
  /// Encountered: silhouette, name and types are known.
  seen(1),

  /// Caught or fully researched: everything is known.
  caught(2);

  const DexLevel(this.value);

  final int value;

  static DexLevel? fromValue(int? v) => switch (v) {
    1 => DexLevel.seen,
    2 => DexLevel.caught,
    _ => null,
  };
}

/// Details the DM can unlock individually for a species that's only "seen".
enum RevealField {
  artwork,
  flavor,
  size,
  gender,
  abilities,
  stats,
  cry;

  static RevealField? tryParse(String s) {
    for (final f in values) {
      if (f.name == s) return f;
    }
    return null;
  }
}

/// The party's knowledge about one species, synced from the DM.
class DexEntry {
  const DexEntry({
    required this.key,
    required this.level,
    this.fields = const {},
    this.firstSeenAt,
    this.audience = Audience.all,
    this.audienceMissing = false,
  });

  final String key;
  final DexLevel level;
  final Set<RevealField> fields;
  final DateTime? firstSeenAt;

  /// Who knows about it. Entries from before split parties have none
  /// stored ([audienceMissing]) and count as everyone's.
  final List<String> audience;
  final bool audienceMissing;

  bool reveals(RevealField field) =>
      level == DexLevel.caught || fields.contains(field);

  factory DexEntry.fromJson(String key, Map<String, dynamic> json) => DexEntry(
    key: key,
    level: DexLevel.fromValue(json['level'] as int?) ?? DexLevel.seen,
    fields: {
      for (final f in json['fields'] as List? ?? const [])
        ?RevealField.tryParse(f as String),
    },
    firstSeenAt: (json['firstSeenAt'] as Timestamp?)?.toDate(),
    audience: Audience.parse(json['audience']),
    audienceMissing: json['audience'] == null,
  );
}

/// What a given viewer may see of a species.
class DexVisibility {
  const DexVisibility({required this.entry, required this.isDm});

  final DexEntry? entry;
  final bool isDm;

  bool get discovered => entry != null;

  /// Whether the species appears in the viewer's dex at all.
  bool get listed => isDm || discovered;

  bool shows(RevealField field) => isDm || (entry?.reveals(field) ?? false);

  /// Whether players can see [field] — used to mark hidden info for the DM.
  bool playersSee(RevealField field) => entry?.reveals(field) ?? false;
}

/// Who may see shared campaign content when the party splits up: everyone
/// (`['all']`) or a list of member uids. Stored as `audience` on documents.
abstract final class Audience {
  static const everyone = 'all';
  static const all = [everyone];

  static List<String> parse(Object? json) {
    final list = [...?(json as List?)?.cast<String>()];
    return list.isEmpty ? all : list;
  }

  static bool isEveryone(List<String> audience) => audience.contains(everyone);

  static bool includes(List<String> audience, String? uid) =>
      isEveryone(audience) || (uid != null && audience.contains(uid));
}
