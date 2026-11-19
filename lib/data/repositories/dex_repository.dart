import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';

/// The party's discoveries. Only the DM may write (enforced by the rules).
class DexRepository {
  DexRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _dex(String cid) =>
      _db.collection('campaigns').doc(cid).collection('dex');

  Stream<Map<String, DexEntry>> watch(String cid) => _dex(cid).snapshots().map(
    (q) => {for (final d in q.docs) d.id: DexEntry.fromJson(d.id, d.data())},
  );

  /// Sets the level of [speciesKey]; `null` hides it again.
  Future<void> setLevel(
    String cid,
    String speciesKey,
    DexLevel? level, {
    DexEntry? current,
  }) {
    final ref = _dex(cid).doc(speciesKey);
    if (level == null) return ref.delete();
    return ref.set({
      'level': level.value,
      'fields': [for (final f in current?.fields ?? const {}) f.name],
      'updatedAt': FieldValue.serverTimestamp(),
      if (current == null) 'firstSeenAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setFields(
    String cid,
    String speciesKey,
    Set<RevealField> fields,
  ) => _dex(cid).doc(speciesKey).update({
    'fields': [for (final f in fields) f.name],
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

final dexRepositoryProvider = Provider<DexRepository>(
  (ref) => DexRepository(ref.watch(firestoreProvider)),
);
