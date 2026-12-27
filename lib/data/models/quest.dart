import 'package:cloud_firestore/cloud_firestore.dart';

/// A task the party took on, or a rumour they heard.
enum QuestKind {
  quest,
  rumor;

  static QuestKind parse(Object? v) =>
      values.where((k) => k.name == v).firstOrNull ?? quest;
}

enum QuestStatus {
  open,
  done,
  failed;

  static QuestStatus parse(Object? v) =>
      values.where((s) => s.name == v).firstOrNull ?? open;
}

/// An entry in the quest log. An empty [audience] is a DM draft that no
/// player sees yet.
class Quest {
  const Quest({
    required this.id,
    required this.title,
    this.kind = QuestKind.quest,
    this.status = QuestStatus.open,
    this.description = '',
    this.place = '',
    this.audience = const ['all'],
    this.createdAt,
  });

  /// Empty for one that isn't saved yet.
  final String id;
  final String title;
  final QuestKind kind;
  final QuestStatus status;
  final String description;

  /// Where it's set (free text, e.g. a place on the map).
  final String place;
  final List<String> audience;
  final DateTime? createdAt;

  bool get isOpen => status == QuestStatus.open;

  factory Quest.fromJson(String id, Map<String, dynamic> json) => Quest(
    id: id,
    title: json['title'] as String? ?? '',
    kind: QuestKind.parse(json['kind']),
    status: QuestStatus.parse(json['status']),
    description: json['description'] as String? ?? '',
    place: json['place'] as String? ?? '',
    audience: [...?(json['audience'] as List?)?.cast<String>()],
    createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'kind': kind.name,
    'status': status.name,
    'description': description.trim(),
    'place': place.trim(),
    'audience': audience,
  };

  Quest copyWith({
    String? title,
    QuestKind? kind,
    QuestStatus? status,
    String? description,
    String? place,
    List<String>? audience,
  }) => Quest(
    id: id,
    title: title ?? this.title,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    description: description ?? this.description,
    place: place ?? this.place,
    audience: audience ?? this.audience,
    createdAt: createdAt,
  );
}

/// What a player should hear about when the quest log changes.
enum QuestNews { added, done, failed }

/// Quests that are new in [after], or that were finished since [before].
List<(Quest, QuestNews)> questNews(List<Quest> before, List<Quest> after) {
  final old = {for (final q in before) q.id: q};
  final news = <(Quest, QuestNews)>[];
  for (final q in after) {
    final was = old[q.id];
    if (was == null) {
      news.add((q, QuestNews.added));
    } else if (was.isOpen && !q.isOpen) {
      news.add((
        q,
        q.status == QuestStatus.done ? QuestNews.done : QuestNews.failed,
      ));
    }
  }
  return news;
}
