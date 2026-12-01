import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

class Destination {
  final String id;
  final String providerId;
  final String name;
  final String country;
  final String description;
  final String imageUrl;
  final String category; // DestinationCategory.value
  final double estimatedCost; // USD, per person
  final double rating;
  final bool isSuspended; // set by admins only
  final int reviewCount;
  final double latitude;
  final double longitude;
  final bool isFeatured; // decided by admins
  final bool isPopular; // decided by admins
  final bool isActive; // published (visible to travelers)
  final bool isDeleted; // soft delete
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Destination({
    this.id = '',
    this.providerId = '',
    required this.name,
    required this.country,
    required this.description,
    required this.imageUrl,
    required this.category,
    required this.estimatedCost,
    required this.latitude,
    required this.longitude,
    this.rating = 0,
    this.reviewCount = 0,
    this.isFeatured = false,
    this.isPopular = false,
    this.isActive = true,
    this.isSuspended = false,
    this.isDeleted = false,
    this.createdAt,
    this.updatedAt,
  });

  factory Destination.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Destination(
      id: doc.id,
      providerId: parseString(d['providerId']),
      name: parseString(d['name']),
      country: parseString(d['country']),
      description: parseString(d['description']),
      imageUrl: parseString(d['imageUrl']),
      isSuspended: d['isSuspended'] ?? false,
      category: parseString(d['category']),
      estimatedCost: parseDouble(d['estimatedCost']),
      rating: parseDouble(d['rating']),
      reviewCount: parseInt(d['reviewCount']),
      latitude: parseDouble(d['latitude']),
      longitude: parseDouble(d['longitude']),
      isFeatured: d['isFeatured'] ?? false,
      isPopular: d['isPopular'] ?? false,
      isActive: d['isActive'] ?? true,
      isDeleted: d['isDeleted'] ?? false,
      createdAt: parseDate(d['createdAt']),
      updatedAt: parseDate(d['updatedAt']),
    );
  }

  /// Only the fields a provider fills in the form.
  Map<String, dynamic> toEditableMap() => {
    'name': name,
    'country': country,
    'description': description,
    'imageUrl': imageUrl,
    'category': category,
    'estimatedCost': estimatedCost,
    'latitude': latitude,
    'longitude': longitude,
  };

  bool get isVisibleToTravelers => isActive && !isDeleted && !isSuspended;
}