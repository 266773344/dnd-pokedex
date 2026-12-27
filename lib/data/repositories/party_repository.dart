import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';
import '../models/party.dart';

/// The encounter log (DM writes) and the trainers' Pokémon and bags. Everyone
/// in the campaign can see the latter; players may change their own, the DM
/// everyone's.
class PartyRepository {
  PartyRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _team(String cid) =>
      _db.collection('campaigns').doc(cid).collection('team');

  CollectionReference<Map<String, dynamic>> _bags(String cid) =>
      _db.collection('campaigns').doc(cid).collection('bags');

  CollectionReference<Map<String, dynamic>> _encounters(String cid) =>
      _db.collection('campaigns').doc(cid).collection('encounters');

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

  Stream<List<PartyPokemon>> watchTeam(String cid) => _team(cid)
      .snapshots()
      .map(
        (q) => [for (final d in q.docs) PartyPokemon.fromJson(d.id, d.data())],
      );

  /// Item counts per trainer uid.
  Stream<Map<String, Map<String, int>>> watchBags(String cid) =>
      _bags(cid).snapshots().map(
        (q) => {
          for (final d in q.docs)
            d.id: {
              for (final MapEntry(:key, :value)
                  in (d.data()['items'] as Map? ?? const {}).entries)
                if ((value as num) > 0) key as String: value.toInt(),
            },
        },
      );

  /// Returns the new Pokémon's id.
  Future<String> add(String cid, PartyPokemon pokemon) async {
    final ref = _team(cid).doc();
    await ref.set({
      ...pokemon.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Changes only [fields], so the DM and the player can edit different
  /// things at the same time.
  Future<void> update(
    String cid,
    PartyPokemon pokemon,
    Map<String, Object?> fields,
  ) =>
      _team(cid)
          .doc(pokemon.id)
          .update({if (pokemon.isLegacy) ...pokemon.toJson(), ...fields});

  Future<void> addMove(String cid, PartyPokemon pokemon, String moveId) =>
      update(cid, pokemon, {
        'moves': pokemon.isLegacy ? [moveId] : FieldValue.arrayUnion([moveId]),
      });

  Future<void> removeMove(String cid, PartyPokemon pokemon, String moveId) =>
      update(cid, pokemon, {
        'moves': FieldValue.arrayRemove([moveId]),
      });

  Future<void> release(String cid, String id) => _team(cid).doc(id).delete();

  /// Adds [delta] (may be negative) of an item. [current] is the count shown
  /// to the user; the item is dropped once nothing would be left.
  Future<void> changeItem(
    String cid,
    String uid,
    String itemId, {
    required int delta,
    required int current,
  }) => _bags(cid).doc(uid).set({
    'items': {
      itemId: current + delta <= 0
          ? FieldValue.delete()
          : FieldValue.increment(delta),
    },
  }, SetOptions(merge: true));

  /// Hands everything of [from] to [to], e.g. after a player reinstalled the
  /// app and rejoined as a new member.
  Future<void> transferAll(
    String cid, {
    required String from,
    required String to,
    required List<PartyPokemon> pokemon,
    required Map<String, int> items,
  }) {
    final batch = _db.batch();
    for (final p in pokemon.where((p) => p.ownerUid == from)) {
      batch.update(_team(cid).doc(p.id), {'ownerUid': to});
    }
    if (items.isNotEmpty) {
      batch.set(_bags(cid).doc(to), {
        'items': {
          for (final MapEntry(:key, :value) in items.entries)
            key: FieldValue.increment(value),
        },
      }, SetOptions(merge: true));
    }
    batch.delete(_bags(cid).doc(from));
    return batch.commit();
  }
}

final partyRepositoryProvider = Provider<PartyRepository>(
  (ref) => PartyRepository(ref.watch(firestoreProvider)),
);
