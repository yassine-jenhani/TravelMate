import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String photoUrl;
  final String preferredLanguage; // fr | en | ar
  final String themeMode; // light | dark | system
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl = '',
    this.preferredLanguage = 'en',
    this.themeMode = 'light',
    this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return UserModel(
      uid: doc.id,
      name: parseString(d['name']),
      email: parseString(d['email']),
      photoUrl: parseString(d['photoUrl']),
      preferredLanguage: d['preferredLanguage'] ?? 'en',
      themeMode: d['themeMode'] ?? 'light',
      createdAt: parseDate(d['createdAt']),
    );
  }

  /// Only the fields the user can edit (used by the profile form and settings).
  Map<String, dynamic> toUpdateMap() => {
    'name': name,
    'photoUrl': photoUrl,
    'preferredLanguage': preferredLanguage,
    'themeMode': themeMode,
  };

  UserModel copyWith({
    String? name,
    String? photoUrl,
    String? preferredLanguage,
    String? themeMode,
  }) =>
      UserModel(
        uid: uid,
        name: name ?? this.name,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        preferredLanguage: preferredLanguage ?? this.preferredLanguage,
        themeMode: themeMode ?? this.themeMode,
        createdAt: createdAt,
      );
}