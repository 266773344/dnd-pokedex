import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dm_notes.dart';
import '../models/species.dart';

/// DM-made Pokémon and the DM's private notes.
///
/// Players may only read a custom species once it's revealed (its dex entry
/// exists), so they fetch revealed ones one by one; the DM lists them all.
class CustomSpeciesRepository {
  CustomSpeciesRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _custom(String cid) =>
      _db.collection('campaigns').doc(cid).collection('customSpecies');

  DocumentReference<Map<String, dynamic>> _notes(String cid, String key) =>
      _db.collection('campaigns').doc(cid).collection('dmPrivate').doc(key);

  Stream<List<Species>> watchAll(String cid) => _custom(cid)
      .orderBy('number')
      .snapshots()
      .map(
        (q) => [for (final d in q.docs) Species.fromCustomJson(d.id, d.data())],
      );

  Stream<Species?> watchOne(String cid, String id) => _custom(cid)
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Species.fromCustomJson(d.id, d.data()!) : null);

  /// Creates (when [species] has no id yet) or replaces a custom species.
  /// Returns its key.
  Future<String> save(String cid, Species species) async {
    final ref = species.customId == null || species.customId!.isEmpty
        ? _custom(cid).doc()
        : _custom(cid).doc(species.customId);
    await ref.set({
      ...species.toCustomJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return '${Species.customPrefix}${ref.id}';
  }

  /// Removes the species together with its dex entry and the DM's notes.
  Future<void> delete(String cid, String id) {
    final key = '${Species.customPrefix}$id';
    return (_db.batch()
          ..delete(_custom(cid).doc(id))
          ..delete(_db.doc('campaigns/$cid/dex/$key'))
          ..delete(_notes(cid, key)))
        .commit();
  }

  Stream<DmNotes> watchNotes(String cid, String speciesKey) =>
      _notes(cid, speciesKey).snapshots().map(
        (d) => d.exists ? DmNotes.fromJson(d.data()!) : const DmNotes(),
      );

  Future<void> saveNotes(String cid, String speciesKey, DmNotes notes) =>
      notes.isEmpty
      ? _notes(cid, speciesKey).delete()
      : _notes(cid, speciesKey).set(notes.toJson());
}

final customSpeciesRepositoryProvider = Provider<CustomSpeciesRepository>(
  (ref) => CustomSpeciesRepository(ref.watch(firestoreProvider)),
);
