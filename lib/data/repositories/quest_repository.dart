import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';
import '../models/quest.dart';

/// The quest and rumour log (DM writes).
class QuestRepository {
  QuestRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _quests(String cid) =>
      _db.collection('campaigns').doc(cid).collection('quests');

  /// Newest first. Players only get the ones shared with them.
  Stream<List<Quest>> watchQuests(String cid, {String? playerUid}) {
    Query<Map<String, dynamic>> q = _quests(cid);
    if (playerUid != null) {
      q = q.where('audience', arrayContainsAny: [Audience.everyone, playerUid]);
    }
    return q.snapshots().map(
      (s) => [for (final d in s.docs) Quest.fromJson(d.id, d.data())]
        ..sort(
          (a, b) => (b.createdAt ?? DateTime(3000)).compareTo(
            a.createdAt ?? DateTime(3000),
          ),
        ),
    );
  }

  Future<void> saveQuest(String cid, Quest quest) {
    if (quest.id.isEmpty) {
      return _quests(cid)
          .add({...quest.toJson(), 'createdAt': FieldValue.serverTimestamp()});
    }
    // Merge keeps `createdAt`.
    return _quests(cid)
        .doc(quest.id)
        .set(quest.toJson(), SetOptions(merge: true));
  }

  Future<void> setStatus(String cid, String id, QuestStatus status) =>
      _quests(cid).doc(id).update({'status': status.name});

  Future<void> deleteQuest(String cid, String id) =>
      _quests(cid).doc(id).delete();
}

final questRepositoryProvider = Provider<QuestRepository>(
  (ref) => QuestRepository(ref.watch(firestoreProvider)),
);
