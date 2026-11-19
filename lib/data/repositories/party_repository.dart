import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';
import '../models/party.dart';

/// The encounter log (DM writes) and the players' teams.
class PartyRepository {
  PartyRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _encounters(String cid) =>
      _db.collection('campaigns').doc(cid).collection('encounters');

  CollectionReference<Map<String, dynamic>> _team(String cid) =>
      _db.collection('campaigns').doc(cid).collection('team');

  /// Newest first. Players only get the ones shared with them.
  Stream<List<Encounter>> watchEncounters(String cid, {String? playerUid}) {
    Query<Map<String, dynamic>> q = _encounters(cid);
    if (playerUid != null) {
      q = q.where('audience', arrayContainsAny: [Audience.everyone, playerUid]);
    }
    return q.snapshots().map(
      (s) =>
          [for (final d in s.docs) Encounter.fromJson(d.id, d.data())]
            ..sort((a, b) => b.at.compareTo(a.at)),
    );
  }

  Future<void> saveEncounter(String cid, Encounter e) {
    final ref = e.id.isEmpty
        ? _encounters(cid).doc()
        : _encounters(cid).doc(e.id);
    return ref.set(e.toJson());
  }

  Future<void> deleteEncounter(String cid, String id) =>
      _encounters(cid).doc(id).delete();

  Stream<List<TeamMon>> watchTeam(String cid) => _team(cid).snapshots().map(
    (s) => [for (final d in s.docs) TeamMon.fromJson(d.id, d.data())]
      ..sort(
        (a, b) => (a.createdAt ?? DateTime(3000)).compareTo(
          b.createdAt ?? DateTime(3000),
        ),
      ),
  );

  Future<void> saveTeamMon(String cid, TeamMon mon) {
    if (mon.id.isEmpty) {
      return _team(cid)
          .add({...mon.toJson(), 'createdAt': FieldValue.serverTimestamp()});
    }
    // Merge keeps `createdAt`.
    return _team(cid).doc(mon.id).set(mon.toJson(), SetOptions(merge: true));
  }

  Future<void> setTeamMonHp(String cid, String id, int hp) =>
      _team(cid).doc(id).update({'hp': hp});

  Future<void> deleteTeamMon(String cid, String id) =>
      _team(cid).doc(id).delete();
}

final partyRepositoryProvider = Provider<PartyRepository>(
  (ref) => PartyRepository(ref.watch(firestoreProvider)),
);
