/// A text available in several languages (currently `de` and `en`).
class LocalizedText {
  const LocalizedText(this.values);

  final Map<String, String> values;

  factory LocalizedText.fromJson(Map<String, dynamic>? json) => LocalizedText({
    for (final e in (json ?? const {}).entries)
      if (e.value != null) e.key: e.value as String,
  });

  Map<String, dynamic> toJson() => values;

  /// Text in [lang], falling back to German, then English, then anything.
  String? resolve(String lang) =>
      values[lang] ??
      values['de'] ??
      values['en'] ??
      (values.isEmpty ? null : values.values.first);

  bool get isEmpty => values.isEmpty;
}
