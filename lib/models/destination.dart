import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class Destination {
  final String id;
  final String name;
  final String country;
  final String description;
  final String imageUrl;
  final String category; // beach | mountain | city | culture | adventure | desert
  final double estimatedCost;
  final double rating;
  final int reviewCount;
  final double latitude;
  final double longitude;
  final bool isFeatured;
  final bool isPopular;

  const Destination({
    required this.id,
    required this.name,
    required this.country,
    required this.description,
    required this.imageUrl,
    required this.category,
    required this.estimatedCost,
    this.rating = 0,
    this.reviewCount = 0,
    required this.latitude,
    required this.longitude,
    this.isFeatured = false,
    this.isPopular = false,
  });

  factory Destination.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Destination(
      id: doc.id,
      name: parseString(d['name']),
      country: parseString(d['country']),
      description: parseString(d['description']),
      imageUrl: parseString(d['imageUrl']),
      category: parseString(d['category']),
      estimatedCost: parseDouble(d['estimatedCost']),
      rating: parseDouble(d['rating']),
      reviewCount: parseInt(d['reviewCount']),
      latitude: parseDouble(d['latitude']),
      longitude: parseDouble(d['longitude']),
      isFeatured: d['isFeatured'] ?? false,
      isPopular: d['isPopular'] ?? false,
    );
  }

  /// Used by the seeding script.
  Map<String, dynamic> toMap() => {
    'name': name,
    'country': country,
    'description': description,
    'imageUrl': imageUrl,
    'category': category,
    'estimatedCost': estimatedCost,
    'rating': rating,
    'reviewCount': reviewCount,
    'latitude': latitude,
    'longitude': longitude,
    'isFeatured': isFeatured,
    'isPopular': isPopular,
  };
}