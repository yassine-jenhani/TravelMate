import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';
import 'reservation_status.dart';

class Reservation {
  final String id;
  final String userId;
  final String activityId;
  final String activityTitle;
  final String destinationId;
  final String destinationName;
  final DateTime date;
  final String timeSlot; // "HH:mm"
  final int participants;
  final double totalPrice;
  final String currency;
  final ReservationStatus status;
  final String reference; // e.g. TM-261109-K7P2
  final DateTime? createdAt;

  const Reservation({
    required this.id,
    required this.userId,
    required this.activityId,
    required this.activityTitle,
    required this.destinationId,
    required this.destinationName,
    required this.date,
    required this.timeSlot,
    required this.participants,
    required this.totalPrice,
    this.currency = 'USD',
    this.status = ReservationStatus.pending,
    required this.reference,
    this.createdAt,
  });

  factory Reservation.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Reservation(
      id: doc.id,
      userId: parseString(d['userId']),
      activityId: parseString(d['activityId']),
      activityTitle: parseString(d['activityTitle']),
      destinationId: parseString(d['destinationId']),
      destinationName: parseString(d['destinationName']),
      date: parseDate(d['date']) ?? DateTime.now(),
      timeSlot: parseString(d['timeSlot']),
      participants: parseInt(d['participants']),
      totalPrice: parseDouble(d['totalPrice']),
      currency: d['currency'] ?? 'USD',
      status: ReservationStatus.fromValue(d['status'] as String?),
      reference: parseString(d['reference']),
      createdAt: parseDate(d['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'activityId': activityId,
    'activityTitle': activityTitle,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'date': Timestamp.fromDate(date),
    'timeSlot': timeSlot,
    'participants': participants,
    'totalPrice': totalPrice,
    'currency': currency,
    'status': status.value,
    'reference': reference,
  };

  /// A reservation can be cancelled while it is active and the date is still ahead.
  bool get canCancel =>
      (status == ReservationStatus.pending ||
          status == ReservationStatus.confirmed) &&
          date.isAfter(DateTime.now());

  /// Generates a readable reference such as TM-261109-K7P2.
  static String generateReference() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I confusion
    final rnd = Random.secure();
    final code = List.generate(4, (_) => chars[rnd.nextInt(chars.length)]).join();
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'TM-${two(now.year % 100)}${two(now.month)}${two(now.day)}-$code';
  }
}