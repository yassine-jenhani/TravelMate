import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class Activity {
  final String id;
  final String destinationId;
  final String title;
  final String description;
  final String imageUrl;
  final double price; // per person
  final String currency;
  final int durationMinutes;
  final double rating;
  final List<String> availableSlots; // e.g. ["09:00", "14:00"]
  final int maxParticipants; // per reservation

  const Activity({
    required this.id,
    required this.destinationId,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.price,
    this.currency = 'USD',
    required this.durationMinutes,
    this.rating = 0,
    this.availableSlots = const [],
    this.maxParticipants = 10,
  });

  factory Activity.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Activity(
      id: doc.id,
      destinationId: parseString(d['destinationId']),
      title: parseString(d['title']),
      description: parseString(d['description']),
      imageUrl: parseString(d['imageUrl']),
      price: parseDouble(d['price']),
      currency: d['currency'] ?? 'USD',
      durationMinutes: parseInt(d['durationMinutes']),
      rating: parseDouble(d['rating']),
      availableSlots: parseStringList(d['availableSlots']),
      maxParticipants: d['maxParticipants'] == null ? 10 : parseInt(d['maxParticipants']),
    );
  }

  Map<String, dynamic> toMap() => {
    'destinationId': destinationId,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
    'price': price,
    'currency': currency,
    'durationMinutes': durationMinutes,
    'rating': rating,
    'availableSlots': availableSlots,
    'maxParticipants': maxParticipants,
  };
}