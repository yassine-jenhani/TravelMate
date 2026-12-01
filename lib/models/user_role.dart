enum UserRole {
  traveler('traveler'),
  admin('admin'),
  superAdmin('super_admin'),
  destinationProvider('destination_provider');

  const UserRole(this.value);

  /// The string stored in Firestore and in the custom claim.
  final String value;

  /// Unknown or missing values fall back to the least privileged role.
  static UserRole fromValue(String? v) => UserRole.values.firstWhere(
        (r) => r.value == v,
    orElse: () => UserRole.traveler,
  );

  // ---------- Privileges ----------
  bool get isSuperAdmin => this == UserRole.superAdmin;

  /// Admin or super admin.
  bool get isAdmin => this == UserRole.admin || this == UserRole.superAdmin;

  /// Only the super admin can add/delete admins and list them.
  bool get canManageAdmins => this == UserRole.superAdmin;

  /// Admins can create destination providers and manage the catalog.
  bool get canManageProviders => isAdmin;

  /// Admins and the super admin moderate destinations.
  bool get canModerateDestinations => isAdmin;

  /// Roles that sign in to a back-office area rather than the traveler app.
  bool get isStaff => this != UserRole.traveler;

  /// Only providers create and manage destinations.
  bool get canManageDestinations => this == UserRole.destinationProvider;

  /// Admins and the super admin can view and moderate travelers.
  bool get canManageTravelers => isAdmin;

  /// Human-readable name shown in the drawer badge.
  String get label => switch (this) {
    UserRole.traveler => 'Traveler',
    UserRole.admin => 'Admin',
    UserRole.superAdmin => 'Super Admin',
    UserRole.destinationProvider => 'Destination Provider',
  };
}