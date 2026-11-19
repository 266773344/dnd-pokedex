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
  });

  final String key;
  final DexLevel level;
  final Set<RevealField> fields;
  final DateTime? firstSeenAt;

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
