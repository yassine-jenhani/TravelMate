import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/destination.dart';

class DestinationFailure implements Exception {
  final String message;
  const DestinationFailure(this.message);

  @override
  String toString() => message;
}

class DestinationService {
  DestinationService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('destinations');

  // ---------- Read ----------

  /// Live list of one provider's destinations (soft-deleted ones are hidden),
  /// newest first. Sorting happens here so no composite index is needed.
  Stream<List<Destination>> watchMine(String providerId) {
    return _col
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(Destination.fromFirestore)
          .where((d) => !d.isDeleted)
          .toList();
      final now = DateTime.now(); // a pending write has no server date yet
      list.sort((a, b) =>
          (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list;
    });
  }

  /// Live version of one destination (null if it does not exist).
  Stream<Destination?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Destination.fromFirestore(d) : null);

  // ---------- Create / Update ----------

  Future<void> create({
    required String providerId,
    required Destination draft,
  }) =>
      _guard(() async {
        await _col.add({
          ...draft.toEditableMap(),
          'providerId': providerId,
          'isActive': true,
          'isDeleted': false,
          'isFeatured': false,
          'isSuspended': false,
          'isPopular': false,
          'rating': 0,
          'reviewCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  Future<void> update(String id, Destination draft) => _guard(() async {
    await _col.doc(id).update({
      ...draft.toEditableMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  /// Publish or hide (reversible).
  Future<void> setPublished(String id, bool published) => _guard(() async {
    await _col.doc(id).update({
      'isActive': published,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  /// "Delete": hidden from everybody, never erased.
  Future<void> softDelete(String id) => _guard(() async {
    await _col.doc(id).update({
      'isDeleted': true,
      'isActive': false,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  // ---------- Errors ----------

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e, st) {
      debugPrint('DestinationService: [${e.plugin}/${e.code}] ${e.message}\n$st');
      throw DestinationFailure(switch (e.code) {
        'permission-denied' =>
        'Permission denied. Check that the latest Firestore rules are published.',
        'unavailable' || 'network-request-failed' =>
        'Network error. Check your connection and retry.',
        _ => 'Could not complete the action (${e.code}).',
      });
    } catch (e, st) {
      debugPrint('DestinationService: $e\n$st');
      throw const DestinationFailure('Something went wrong. Please try again.');
    }
  }

  // ---------- Admin (moderation) ----------

  /// Every non-deleted destination, for admins, sorted by name.
  Stream<List<Destination>> watchAll() {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map(Destination.fromFirestore)
          .where((d) => !d.isDeleted)
          .toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  Future<void> setFeatured(String id, bool value) =>
      _guard(() async => _col.doc(id).update({'isFeatured': value}));

  Future<void> setPopular(String id, bool value) =>
      _guard(() async => _col.doc(id).update({'isPopular': value}));

  Future<void> setSuspended(String id, bool value) =>
      _guard(() async => _col.doc(id).update({'isSuspended': value}));
  

  // ---------- Travelers ----------

  /// Destinations travelers may see: published, not deleted, not suspended.
  /// The three filters must match the Security Rules, or Firestore refuses
  /// the whole query. Newest first.
  Stream<List<Destination>> watchVisible() {
    return _col
        .where('isActive', isEqualTo: true)
        .where('isDeleted', isEqualTo: false)
        .where('isSuspended', isEqualTo: false)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(Destination.fromFirestore).toList();
      final now = DateTime.now(); // a pending write has no server date yet
      list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list;
    });
  }
}