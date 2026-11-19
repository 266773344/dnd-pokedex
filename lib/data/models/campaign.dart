import 'package:cloud_firestore/cloud_firestore.dart';

import 'trainer_icon.dart';

class Campaign {
  const Campaign({
    required this.id,
    required this.name,
    required this.dmUid,
    required this.joinCode,
  });

  final String id;
  final String name;
  final String dmUid;
  final String joinCode;

  factory Campaign.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return Campaign(
      id: doc.id,
      name: d['name'] as String,
      dmUid: d['dmUid'] as String,
      joinCode: d['joinCode'] as String,
    );
  }
}

class Member {
  const Member({
    required this.uid,
    required this.displayName,
    this.joinedAt,
    this.icon = TrainerIcon.pokeball,
  });

  final String uid;
  final String displayName;
  final DateTime? joinedAt;

  /// Shown in the player's map pin.
  final TrainerIcon icon;

  factory Member.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return Member(
      uid: doc.id,
      displayName: d['displayName'] as String,
      joinedAt: (d['joinedAt'] as Timestamp?)?.toDate(),
      icon: TrainerIcon.parse(d['icon']),
    );
  }
}
