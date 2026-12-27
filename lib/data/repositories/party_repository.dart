import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/party.dart';

/// The trainers' Pokémon and bags. Everyone in the campaign can see them;
/// players may change their own, the DM everyone's.
class PartyRepository {
  PartyRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _pokemon(String cid) =>
      _db.collection('campaigns').doc(cid).collection('pokemon');

  CollectionReference<Map<String, dynamic>> _bags(String cid) =>
      _db.collection('campaigns').doc(cid).collection('bags');

  Stream<List<PartyPokemon>> watchPokemon(String cid) => _pokemon(cid)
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
    final ref = _pokemon(cid).doc();
    await ref.set({
      ...pokemon.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Changes only [fields], so the DM and the player can edit different
  /// things at the same time.
  Future<void> update(String cid, String id, Map<String, Object?> fields) =>
      _pokemon(cid).doc(id).update(fields);

  Future<void> addMove(String cid, String id, String moveId) =>
      update(cid, id, {
        'moves': FieldValue.arrayUnion([moveId]),
      });

  Future<void> removeMove(String cid, String id, String moveId) =>
      update(cid, id, {
        'moves': FieldValue.arrayRemove([moveId]),
      });

  Future<void> release(String cid, String id) => _pokemon(cid).doc(id).delete();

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
      batch.update(_pokemon(cid).doc(p.id), {'ownerUid': to});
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
