import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';
import '../models/region.dart';

/// The region map: places, routes and party markers (DM writes).
class RegionRepository {
  RegionRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String cid, String name) =>
      _db.collection('campaigns').doc(cid).collection(name);

  CollectionReference<Map<String, dynamic>> _places(String cid) =>
      _col(cid, 'places');
  CollectionReference<Map<String, dynamic>> _routes(String cid) =>
      _col(cid, 'routes');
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

  Stream<List<MapRoute>> watchRoutes(String cid, {String? playerUid}) =>
      _watch(_routes(cid), playerUid, MapRoute.fromJson);

  Stream<List<PartyMarker>> watchMarkers(String cid, {String? playerUid}) =>
      _watch(_markers(cid), playerUid, PartyMarker.fromJson);

  DocumentReference<Map<String, dynamic>> _layout(String cid) =>
      _col(cid, 'region').doc('layout');

  /// Positions of everything (no names), readable by every member.
  Stream<RegionLayout?> watchLayout(String cid) =>
      _layout(cid)
          .snapshots()
          .map((d) => d.exists ? RegionLayout.fromJson(d.data()) : null);

  Future<void> saveLayout(String cid, RegionLayout layout) =>
      _layout(cid).set(layout.toJson());

  /// Shows or hides [place]; routes to places its viewers already know are
  /// revealed with it, so they see how to get there.
  Future<void> setPlaceAudience(
    String cid,
    MapPlace place,
    List<String> audience,
    RegionMap map,
  ) {
    final batch = _db.batch()
      ..update(_places(cid).doc(place.id), {'audience': audience});
    for (final r in map.routes) {
      final otherId = r.fromId == place.id
          ? r.toId
          : r.toId == place.id
          ? r.fromId
          : null;
      final other = otherId == null ? null : map.placeById(otherId);
      if (other == null || other.hidden) continue;
      final sees = MapAudience.intersect(audience, other.audience);
      if (sees.isEmpty || MapAudience.covers(r.audience, sees)) continue;
      batch.update(_routes(cid).doc(r.id), {
        'audience': MapAudience.union(r.audience, sees),
      });
    }
    return batch.commit();
  }

  /// Saves [p]; a new one when its id is empty. Returns the id.
  Future<String> savePlace(String cid, MapPlace p) async {
    final ref = p.id.isEmpty ? _places(cid).doc() : _places(cid).doc(p.id);
    await ref.set(p.toJson());
    return ref.id;
  }

  Future<String> saveRoute(String cid, MapRoute r) async {
    final ref = r.id.isEmpty ? _routes(cid).doc() : _routes(cid).doc(r.id);
    await ref.set(r.toJson());
    return ref.id;
  }

  Future<void> deleteRoute(String cid, String id) =>
      _routes(cid).doc(id).delete();

  /// Deletes a place with its routes and any party marker on it.
  Future<void> deletePlace(String cid, String id, RegionMap map) {
    final batch = _db.batch()..delete(_places(cid).doc(id));
    for (final r in map.routes) {
      if (r.fromId == id || r.toId == id) batch.delete(_routes(cid).doc(r.id));
    }
    for (final m in map.markers) {
      if (m.placeId == id) batch.delete(_markers(cid).doc(m.id));
    }
    return batch.commit();
  }

  /// Moves [group] (everyone, or some player uids) to [placeId].
  ///
  /// Those players leave their current markers, and groups that end up all
  /// in one place merge back into a single party. The place, and a route
  /// from where the group was, are revealed to the group.
  Future<void> moveParty(
    String cid, {
    required String placeId,
    required List<String> group,
    required List<String> playerUids,
    required RegionMap map,
  }) {
    final everyone = Audience.isEveryone(group);
    Set<String> members(List<String> a) =>
        Audience.isEveryone(a) ? playerUids.toSet() : a.toSet();
    final moving = everyone ? playerUids.toSet() : group.toSet();

    // Groups after the move: placeId -> uids.
    final from = <String>{};
    final next = <(String, Set<String>)>[];
    for (final m in map.markers) {
      final inGroup = members(m.audience);
      if (inGroup.any(moving.contains) || everyone) from.add(m.placeId);
      final rest = inGroup.difference(moving);
      if (rest.isNotEmpty) next.add((m.placeId, rest));
    }
    next.add((placeId, moving));

    final batch = _db.batch();
    final places = {for (final (p, _) in next) p};
    final merged = everyone || places.length == 1;
    for (final m in map.markers) {
      if (!(merged && m.id == 'party')) batch.delete(_markers(cid).doc(m.id));
    }
    if (merged) {
      batch.set(
        _markers(cid).doc('party'),
        PartyMarker(id: 'party', placeId: placeId).toJson(),
      );
    } else {
      // One marker per place, merging groups that share it.
      for (final p in places) {
        final uids = {
          for (final (q, u) in next)
            if (q == p) ...u,
        }.toList()..sort();
        batch.set(
          _markers(cid).doc(),
          PartyMarker(id: '', placeId: p, audience: uids).toJson(),
        );
      }
    }

    final seenBy = everyone ? Audience.all : (moving.toList()..sort());
    if (map.placeById(placeId) case final place?) {
      if (!MapAudience.covers(place.audience, seenBy)) {
        batch.update(_places(cid).doc(placeId), {
          'audience': MapAudience.union(place.audience, seenBy),
        });
      }
    }
    for (final r in map.routes) {
      if (from.any((f) => r.connects(f, placeId)) &&
          !MapAudience.covers(r.audience, seenBy)) {
        batch.update(_routes(cid).doc(r.id), {
          'audience': MapAudience.union(r.audience, seenBy),
        });
      }
    }
    return batch.commit();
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
