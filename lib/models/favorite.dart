import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class Favorite {
  final String id;
  final String userId;
  final String destinationId;
  final DateTime? createdAt;

  const Favorite({
    required this.id,
    required this.userId,
    required this.destinationId,
    this.createdAt,
  });

  static String buildId(String userId, String destinationId) =>
      '${userId}_$destinationId';

  factory Favorite.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Favorite(
      id: doc.id,
      userId: parseString(d['userId']),
      destinationId: parseString(d['destinationId']),
      createdAt: parseDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'destinationId': destinationId,
  };
}