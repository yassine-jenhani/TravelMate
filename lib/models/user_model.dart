import 'package:cloud_firestore/cloud_firestore.dart';
import 'model_utils.dart';
import 'user_role.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String photoUrl;
  final String preferredLanguage; // fr | en | ar
  final String themeMode; // light | dark | system
  final UserRole role;
  final bool isActive;
  final String createdBy;
  final bool isDeleted;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.isActive = true,
    this.isDeleted = false,
    this.createdBy = '',
    this.photoUrl = '',
    this.preferredLanguage = 'en',
    this.themeMode = 'light',
    this.role = UserRole.traveler,
    this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return UserModel(
      uid: doc.id,
      name: parseString(d['name']),
      email: parseString(d['email']),
      photoUrl: parseString(d['photoUrl']),
      isActive: d['isActive'] ?? true,
      isDeleted: d['isDeleted'] ?? false,
      createdBy: parseString(d['createdBy']),
      preferredLanguage: d['preferredLanguage'] ?? 'en',
      themeMode: d['themeMode'] ?? 'light',
      role: UserRole.fromValue(d['role'] as String?),
      createdAt: parseDate(d['createdAt']),
    );
  }

  /// Only the fields the user can edit. The role is deliberately excluded:
  /// it can never be changed from the profile or settings forms.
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
        isDeleted: isDeleted,
        isActive: isActive,
        createdBy: createdBy,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        preferredLanguage: preferredLanguage ?? this.preferredLanguage,
        themeMode: themeMode ?? this.themeMode,
        role: role, // not editable through copyWith
        createdAt: createdAt,
      );
}