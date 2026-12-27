import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../models/campaign.dart';
import '../models/trainer_icon.dart';

/// Thrown for user-facing failures (wrong code etc.).
class CampaignException implements Exception {
  const CampaignException(this.code);

  /// One of: `invalid-join-code`, `invalid-recovery-code`.
  final String code;

  @override
  String toString() => 'CampaignException($code)';
}

/// Result of creating or recovering a campaign as DM.
class DmCredentials {
  const DmCredentials({required this.campaignId, required this.recoveryCode});

  final String campaignId;

  /// `<campaignId>.<secret>`: lets the DM reclaim the campaign after a
  /// reinstall or from a new phone. Must be kept private.
  final String recoveryCode;
}

class CampaignRepository {
  CampaignRepository(this._db, this._auth, {Random? random})
    : _random = random ?? Random.secure();

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  final Random _random;

  /// Unambiguous characters (no 0/O, 1/I/L).
  static const _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const joinCodeLength = 6;

  DocumentReference<Map<String, dynamic>> _campaign(String cid) =>
      _db.collection('campaigns').doc(cid);

  DocumentReference<Map<String, dynamic>> _member(String cid, String uid) =>
      _campaign(cid).collection('members').doc(uid);

  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final cred = await _auth.signInAnonymously();
    return cred.user!.uid;
  }

  String _randomString(int length, [String alphabet = _codeAlphabet]) =>
      List.generate(
        length,
        (_) => alphabet[_random.nextInt(alphabet.length)],
      ).join();

  static String hashSecret(String secret) =>
      sha256.convert(utf8.encode(secret)).toString();

  static String normalizeJoinCode(String code) =>
      code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  /// What a join QR code holds.
  static const joinLinkPrefix = 'pokedex-join:';

  static String joinLink(String code) => '$joinLinkPrefix$code';

  /// The join code in a scanned QR code (a join link or a bare code), or
  /// null if it isn't one.
  static String? joinCodeFromScan(String raw) {
    final text = raw.trim();
    final code = normalizeJoinCode(
      text.startsWith(joinLinkPrefix)
          ? text.substring(joinLinkPrefix.length)
          : text,
    );
    return code.length == joinCodeLength && text.length <= 40 ? code : null;
  }

  Future<DmCredentials> create({
    required String name,
    required String displayName,
  }) async {
    final uid = await _uid();
    final cid = _db.collection('campaigns').doc().id;
    final secret = _randomString(24);
    // A taken join code makes the batch fail (joinCodes can't be overwritten),
    // so retry with a fresh one.
    for (var attempt = 0; ; attempt++) {
      final joinCode = _randomString(joinCodeLength);
      final batch = _db.batch()
        ..set(_campaign(cid), {
          'name': name.trim(),
          'dmUid': uid,
          'joinCode': joinCode,
          'dmRecoveryHash': hashSecret(secret),
          'createdAt': FieldValue.serverTimestamp(),
        })
        ..set(_db.collection('joinCodes').doc(joinCode), {'campaignId': cid})
        ..set(_member(cid, uid), {
          'displayName': displayName.trim(),
          'joinedAt': FieldValue.serverTimestamp(),
        });
      try {
        await batch.commit();
        return DmCredentials(campaignId: cid, recoveryCode: '$cid.$secret');
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' || attempt >= 3) rethrow;
      }
    }
  }

  /// Changes the symbol in the current player's map pin.
  Future<void> setIcon(String cid, TrainerIcon icon) async =>
      _member(cid, await _uid()).update({'icon': icon.name});

  /// Joins via join code and returns the campaign id.
  Future<String> join({
    required String joinCode,
    required String displayName,
    TrainerIcon? icon,
  }) async {
    final uid = await _uid();
    final code = normalizeJoinCode(joinCode);
    if (code.length != joinCodeLength) {
      throw const CampaignException('invalid-join-code');
    }
    final lookup = await _db.collection('joinCodes').doc(code).get();
    final cid = lookup.data()?['campaignId'] as String?;
    if (cid == null) throw const CampaignException('invalid-join-code');

    await _upsertMember(cid, uid, displayName, joinCode: code, icon: icon);
    return cid;
  }

  /// Reclaims the DM role with a recovery code. Returns the new recovery code
  /// (the old one stops working).
  Future<DmCredentials> recover({
    required String recoveryCode,
    required String displayName,
  }) async {
    final uid = await _uid();
    final parts = recoveryCode.trim().split('.');
    if (parts.length != 2 || parts.any((p) => p.isEmpty)) {
      throw const CampaignException('invalid-recovery-code');
    }
    final [cid, secret] = parts;
    final newSecret = _randomString(24);
    try {
      await _campaign(cid).update({
        'dmUid': uid,
        'recoveryProof': secret,
        'dmRecoveryHash': hashSecret(newSecret),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') {
        throw const CampaignException('invalid-recovery-code');
      }
      rethrow;
    }
    // The proof is worthless now (hash rotated) but don't leave it around.
    await _campaign(cid).update({'recoveryProof': FieldValue.delete()});
    await _upsertMember(cid, uid, displayName);
    return DmCredentials(campaignId: cid, recoveryCode: '$cid.$newSecret');
  }

  Future<void> _upsertMember(
    String cid,
    String uid,
    String displayName, {
    String? joinCode,
    TrainerIcon? icon,
  }) async {
    final ref = _member(cid, uid);
    DocumentSnapshot<Map<String, dynamic>>? existing;
    try {
      existing = await ref.get();
    } on FirebaseException catch (e) {
      // Not a member yet → not allowed to read.
      if (e.code != 'permission-denied') rethrow;
    }
    if (existing?.exists ?? false) {
      await ref.update({
        'displayName': displayName.trim(),
        'icon': ?icon?.name,
      });
      return;
    }
    try {
      await ref.set({
        'displayName': displayName.trim(),
        'joinedAt': FieldValue.serverTimestamp(),
        'joinCode': ?joinCode,
        'icon': ?icon?.name,
      });
    } on FirebaseException catch (e) {
      // The code was valid a moment ago but has just been rotated.
      if (e.code == 'permission-denied') {
        throw const CampaignException('invalid-join-code');
      }
      rethrow;
    }
  }

  Stream<Campaign> watchCampaign(String cid) =>
      _campaign(cid).snapshots().where((s) => s.exists).map(Campaign.fromDoc);

  /// Whether [uid] is still a member. Open listeners aren't re-checked
  /// against the rules when a member is removed, so the app watches this.
  Stream<bool> watchMembership(String cid, String uid) =>
      _member(cid, uid).snapshots().map((s) => s.exists);

  Stream<List<Member>> watchMembers(String cid) =>
      _campaign(cid)
          .collection('members')
          .orderBy('joinedAt')
          .snapshots()
          .map((q) => q.docs.map(Member.fromDoc).toList());

  Future<void> rename(String cid, String name) =>
      _campaign(cid).update({'name': name.trim()});

  Future<void> setDisplayName(String cid, String displayName) async =>
      _member(cid, await _uid()).update({'displayName': displayName.trim()});

  /// Issues a new join code; the old one stops working.
  Future<String> rotateJoinCode(Campaign campaign) async {
    for (var attempt = 0; ; attempt++) {
      final code = _randomString(joinCodeLength);
      final batch = _db.batch()
        ..set(_db.collection('joinCodes').doc(code), {
          'campaignId': campaign.id,
        })
        ..update(_campaign(campaign.id), {'joinCode': code})
        ..delete(_db.collection('joinCodes').doc(campaign.joinCode));
      try {
        await batch.commit();
        return code;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' || attempt >= 3) rethrow;
      }
    }
  }

  /// Replaces the DM recovery code; returns the new one.
  Future<String> regenerateRecoveryCode(String cid) async {
    final secret = _randomString(24);
    await _campaign(cid).update({'dmRecoveryHash': hashSecret(secret)});
    return '$cid.$secret';
  }

  Future<void> removeMember(String cid, String uid) =>
      _member(cid, uid).delete();

  Future<void> leave(String cid) async => _member(cid, await _uid()).delete();
}

final campaignRepositoryProvider = Provider<CampaignRepository>(
  (ref) => CampaignRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);
