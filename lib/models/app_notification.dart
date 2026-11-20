import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final String referenceId;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.referenceId = '',
    this.isRead = false,
    this.createdAt,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppNotification(
      id: doc.id,
      userId: parseString(d['userId']),
      title: parseString(d['title']),
      body: parseString(d['body']),
      type: parseString(d['type']),
      referenceId: parseString(d['referenceId']),
      isRead: d['isRead'] ?? false,
      createdAt: parseDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'title': title,
    'body': body,
    'type': type,
    'referenceId': referenceId,
    'isRead': isRead,
  };
}