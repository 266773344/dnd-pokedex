import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/cry_player.dart';
import '../../core/firebase/firebase_setup.dart';
import '../models/dex_entry.dart';

/// The party's discoveries. Only the DM may write (enforced by the rules).
class DexRepository {
  DexRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _dex(String cid) =>
      _db.collection('campaigns').doc(cid).collection('dex');

  /// Everything for the DM; for a player only what's shared with them (the
  /// rules only allow exactly this query).
  Stream<Map<String, DexEntry>> watch(String cid, {String? playerUid}) {
    Query<Map<String, dynamic>> q = _dex(cid);
    if (playerUid != null) {
      q = q.where('audience', arrayContainsAny: [Audience.everyone, playerUid]);
    }
    return q.snapshots().map(
      (q) => {for (final d in q.docs) d.id: DexEntry.fromJson(d.id, d.data())},
    );
  }

  /// Sets the level of [speciesKey]; `null` hides it again. New entries are
  /// shared with [audience].
  Future<void> setLevel(
    String cid,
    String speciesKey,
    DexLevel? level, {
    DexEntry? current,
    List<String> audience = Audience.all,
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
        'audience': audience,
        'firstSeenAt': FieldValue.serverTimestamp(),
      },
      if (current != null && current.audienceMissing) 'audience': Audience.all,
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

  Future<void> setAudience(
    String cid,
    String speciesKey,
    List<String> audience,
  ) => _dex(cid).doc(speciesKey).update({
    'audience': audience,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  /// Entries from before split parties have no audience, so players' queries
  /// wouldn't find them. The DM's app adds `['all']`.
  Future<void> backfillAudience(String cid, Iterable<String> keys) async {
    final batch = _db.batch();
    for (final key in keys) {
      batch.update(_dex(cid).doc(key), {'audience': Audience.all});
    }
    await batch.commit();
  }

  DocumentReference<Map<String, dynamic>> _cryDoc(String cid) =>
      _db.collection('campaigns').doc(cid).collection('live').doc('cry');

  /// Plays a cry on the phones of [audience] (one overwritten doc, no
  /// history).
  ///
  /// Only the sound is sent, not which Pokémon it is, so it also works for
  /// custom species the players can't read yet.
  Future<void> broadcastCry(
    String cid,
    CrySource source, {
    List<String> audience = Audience.all,
  }) => _cryDoc(cid).set({
    ...source.toJson(),
    'audience': audience,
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
    required this.source,
    required this.nonce,
    this.audience = Audience.all,
  });

  final CrySource source;
  final String nonce;
  final List<String> audience;

  factory CryBroadcast.fromJson(Map<String, dynamic> json) => CryBroadcast(
    source: CrySource.fromJson(json),
    nonce: json['nonce'] as String,
    audience: Audience.parse(json['audience']),
  );
}

/// Whether a broadcast change should be played on this device: never for the
/// DM, never the value already there when the app connected (so old cries
/// don't replay on launch), only once per nonce, and only if it's meant for
/// [uid].
bool shouldPlayBroadcast(
  CryBroadcast? previous,
  CryBroadcast? next, {
  required bool initialLoad,
  required bool isDm,
  String? uid,
}) =>
    !isDm &&
    !initialLoad &&
    next != null &&
    next.nonce != previous?.nonce &&
    Audience.includes(next.audience, uid);

final dexRepositoryProvider = Provider<DexRepository>(
  (ref) => DexRepository(ref.watch(firestoreProvider)),
);
