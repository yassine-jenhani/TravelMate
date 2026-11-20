import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class Trip {
  final String id;
  final String userId;
  final String title;
  final String destinationId;
  final String destinationName;
  final String destinationImageUrl;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> activityIds;
  final DateTime? createdAt;

  const Trip({
    required this.id,
    required this.userId,
    required this.title,
    required this.destinationId,
    required this.destinationName,
    this.destinationImageUrl = '',
    required this.startDate,
    required this.endDate,
    this.activityIds = const [],
    this.createdAt,
  });

  factory Trip.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Trip(
      id: doc.id,
      userId: parseString(d['userId']),
      title: parseString(d['title']),
      destinationId: parseString(d['destinationId']),
      destinationName: parseString(d['destinationName']),
      destinationImageUrl: parseString(d['destinationImageUrl']),
      startDate: parseDate(d['startDate']) ?? DateTime.now(),
      endDate: parseDate(d['endDate']) ?? DateTime.now(),
      activityIds: parseStringList(d['activityIds']),
      createdAt: parseDate(d['createdAt']),
    );
  }

  /// createdAt is added by the service with FieldValue.serverTimestamp() on creation.
  Map<String, dynamic> toMap() => {
    'userId': userId,
    'title': title,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'destinationImageUrl': destinationImageUrl,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': Timestamp.fromDate(endDate),
    'activityIds': activityIds,
  };

  // Computed, never stored
  bool get isCompleted => endDate.isBefore(DateTime.now());
  bool get isUpcoming => !isCompleted;
  int get durationDays => endDate.difference(startDate).inDays + 1;

  Trip copyWith({
    String? title,
    String? destinationId,
    String? destinationName,
    String? destinationImageUrl,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? activityIds,
  }) =>
      Trip(
        id: id,
        userId: userId,
        title: title ?? this.title,
        destinationId: destinationId ?? this.destinationId,
        destinationName: destinationName ?? this.destinationName,
        destinationImageUrl: destinationImageUrl ?? this.destinationImageUrl,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        activityIds: activityIds ?? this.activityIds,
        createdAt: createdAt,
      );
}