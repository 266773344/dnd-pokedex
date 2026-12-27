import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/dex_region.dart';

/// The DM's own regions. Only the DM may write (enforced by the rules).
class DexRegionRepository {
  DexRegionRepository(this._db);

  final FirebaseFirestore _db;

  static const maxNameLength = 40;

  CollectionReference<Map<String, dynamic>> _regions(String cid) =>
      _db.collection('campaigns').doc(cid).collection('regions');

  Stream<List<DexRegion>> watch(String cid) => _regions(cid)
      .orderBy('name')
      .snapshots()
      .map(
        (q) => [
          for (final d in q.docs)
            DexRegion.custom(d.id, d.data()['name'] as String),
        ],
      );

  /// Returns the new region's id.
  Future<String> add(String cid, String name) async {
    final ref = _regions(cid).doc();
    await ref.set({'name': name.trim()});
    return ref.id;
  }

  Future<void> rename(String cid, String id, String name) =>
      _regions(cid).doc(id).update({'name': name.trim()});

  Future<void> delete(String cid, String id) => _regions(cid).doc(id).delete();
}

final dexRegionRepositoryProvider = Provider<DexRegionRepository>(
  (ref) => DexRegionRepository(ref.watch(firestoreProvider)),
);
