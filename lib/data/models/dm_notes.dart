/// The DM's private notes and D&D stat block for one species. Free text
/// throughout, since every table uses its own conventions (e.g. CR "1/2").
class DmNotes {
  const DmNotes({
    this.notes = '',
    this.hp = '',
    this.ac = '',
    this.cr = '',
    this.speed = '',
    this.attacks = '',
  });

  final String notes;
  final String hp;
  final String ac;
  final String cr;
  final String speed;
  final String attacks;

  static const fieldNames = ['hp', 'ac', 'cr', 'speed', 'attacks', 'notes'];

  bool get isEmpty => toJson().isEmpty;

  factory DmNotes.fromJson(Map<String, dynamic> json) {
    String s(String k) => json[k] as String? ?? '';
    return DmNotes(
      notes: s('notes'),
      hp: s('hp'),
      ac: s('ac'),
      cr: s('cr'),
      speed: s('speed'),
      attacks: s('attacks'),
    );
  }

  /// Only non-empty values.
  Map<String, String> toJson() => {
    for (final (k, v) in [
      ('notes', notes),
      ('hp', hp),
      ('ac', ac),
      ('cr', cr),
      ('speed', speed),
      ('attacks', attacks),
    ])
      if (v.trim().isNotEmpty) k: v.trim(),
  };

  String operator [](String field) => switch (field) {
    'notes' => notes,
    'hp' => hp,
    'ac' => ac,
    'cr' => cr,
    'speed' => speed,
    'attacks' => attacks,
    _ => '',
  };
}
