import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/favorite.dart';

class FavoritesService {
  FavoritesService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('favorites');

  /// Live favorites of one user, newest first.
  /// Sorted here so no composite index is needed.
  Stream<List<Favorite>> watch(String userId) {
    return _col.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final list = snap.docs.map(Favorite.fromFirestore).toList();
      final now = DateTime.now(); // a pending write has no server date yet
      list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
      return list;
    });
  }

  Future<void> add(String userId, String destinationId) =>
      _col.doc(Favorite.buildId(userId, destinationId)).set({
        'userId': userId,
        'destinationId': destinationId,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> remove(String userId, String destinationId) =>
      _col.doc(Favorite.buildId(userId, destinationId)).delete();
}