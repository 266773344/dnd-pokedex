import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';
import '../models/region.dart';

/// The region map: named places and party markers (DM writes).
class RegionRepository {
  RegionRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String cid, String name) =>
      _db.collection('campaigns').doc(cid).collection(name);

  CollectionReference<Map<String, dynamic>> _places(String cid) =>
      _col(cid, 'places');
  CollectionReference<Map<String, dynamic>> _markers(String cid) =>
      _col(cid, 'markers');

  /// Players only get what's shared with them.
  Stream<List<T>> _watch<T>(
    CollectionReference<Map<String, dynamic>> col,
    String? playerUid,
    T Function(String, Map<String, dynamic>) parse,
  ) {
    Query<Map<String, dynamic>> q = col;
    if (playerUid != null) {
      q = q.where('audience', arrayContainsAny: [Audience.everyone, playerUid]);
    }
    return q.snapshots().map(
      (s) => [for (final d in s.docs) parse(d.id, d.data())],
    );
  }

  Stream<List<MapPlace>> watchPlaces(String cid, {String? playerUid}) =>
      _watch(_places(cid), playerUid, MapPlace.fromJson);

  Stream<List<PartyMarker>> watchMarkers(String cid, {String? playerUid}) =>
      _watch(_markers(cid), playerUid, PartyMarker.fromJson);

  /// Saves [p]; a new one when its id is empty. Returns the id.
  Future<String> savePlace(String cid, MapPlace p) async {
    final ref = p.id.isEmpty ? _places(cid).doc() : _places(cid).doc(p.id);
    await ref.set(p.toJson());
    return ref.id;
  }

  Future<void> movePlace(String cid, String id, double x, double y) =>
      _places(cid).doc(id).update({'x': x, 'y': y});

  Future<void> setPlaceAudience(String cid, String id, List<String> a) =>
      _places(cid).doc(id).update({'audience': a});

  Future<void> deletePlace(String cid, String id) =>
      _places(cid).doc(id).delete();

  /// Puts the whole party, as one group, at ([x], [y]).
  Future<void> placeParty(String cid, double x, double y, RegionMap map) {
    final batch = _db.batch();
    for (final m in map.markers) {
      if (m.id != 'party') batch.delete(_markers(cid).doc(m.id));
    }
    batch.set(
      _markers(cid).doc('party'),
      PartyMarker(id: 'party', x: x, y: y).toJson(),
    );
    return batch.commit();
  }

  Future<void> moveMarker(String cid, String id, double x, double y) =>
      _markers(cid).doc(id).update({'x': x, 'y': y});

  /// Splits [group] off the players at [from] into a pin of their own,
  /// right next to it.
  Future<void> splitParty(
    String cid, {
    required PartyMarker from,
    required List<String> group,
    required List<String> playerUids,
  }) {
    final here = from.members(playerUids);
    final moving = [
      for (final u in here)
        if (group.contains(u)) u,
    ]..sort();
    final staying = [
      for (final u in here)
        if (!group.contains(u)) u,
    ]..sort();
    if (moving.isEmpty || staying.isEmpty) return Future.value();
    final x = from.x < 0.95 ? from.x + 0.03 : from.x - 0.03;
    return (_db.batch()
          ..update(_markers(cid).doc(from.id), {'audience': staying})
          ..set(
            _markers(cid).doc(),
            PartyMarker(id: '', x: x, y: from.y, audience: moving).toJson(),
          ))
        .commit();
  }

  /// Takes the party off the map.
  Future<void> clearParty(String cid, RegionMap map) {
    final batch = _db.batch();
    for (final m in map.markers) {
      batch.delete(_markers(cid).doc(m.id));
    }
    return batch.commit();
  }
}

final regionRepositoryProvider = Provider<RegionRepository>(
  (ref) => RegionRepository(ref.watch(firestoreProvider)),
);
