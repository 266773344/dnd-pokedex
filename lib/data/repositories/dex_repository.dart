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
    // Only touch `fields` when creating the entry: rewriting them from the
    // (possibly stale) [current] snapshot would undo a chip toggled a moment
    // before the level change.
    return ref.set({
      'level': level.value,
      'updatedAt': FieldValue.serverTimestamp(),
      if (current == null) ...{
        'fields': <String>[],
        'firstSeenAt': FieldValue.serverTimestamp(),
      },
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

  DocumentReference<Map<String, dynamic>> _cryDoc(String cid) =>
      _db.collection('campaigns').doc(cid).collection('live').doc('cry');

  /// Plays a cry on every player's phone (one overwritten doc, no history).
  Future<void> broadcastCry(
    String cid,
    String speciesKey, {
    bool legacy = false,
  }) => _cryDoc(cid).set({
    'speciesKey': speciesKey,
    'legacy': legacy,
    'nonce': DateTime.now().microsecondsSinceEpoch.toString(),
    'at': FieldValue.serverTimestamp(),
  });

  Stream<CryBroadcast?> watchCryBroadcast(String cid) =>
      _cryDoc(cid)
          .snapshots()
          .map((s) => s.exists ? CryBroadcast.fromJson(s.data()!) : null);
}

/// The DM's latest "you hear a cry …" broadcast.
class CryBroadcast {
  const CryBroadcast({
    required this.speciesKey,
    required this.nonce,
    this.legacy = false,
  });

  final String speciesKey;
  final String nonce;
  final bool legacy;

  factory CryBroadcast.fromJson(Map<String, dynamic> json) => CryBroadcast(
    speciesKey: json['speciesKey'] as String,
    nonce: json['nonce'] as String,
    legacy: json['legacy'] as bool? ?? false,
  );
}

/// Whether a broadcast change should be played on this device: never for the
/// DM, never the value already there when the app connected (so old cries
/// don't replay on launch), and only once per nonce.
bool shouldPlayBroadcast(
  CryBroadcast? previous,
  CryBroadcast? next, {
  required bool initialLoad,
  required bool isDm,
}) => !isDm && !initialLoad && next != null && next.nonce != previous?.nonce;

final dexRepositoryProvider = Provider<DexRepository>(
  (ref) => DexRepository(ref.watch(firestoreProvider)),
);
