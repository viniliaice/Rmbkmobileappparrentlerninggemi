/// Represents an authenticated user of the parent portal.
///
/// Constructed from the `profiles` table (NOT the `users` table —
/// the password column has been removed).
class AppUser {
  final String id;
  final String email;
  final String name;
  final String role;
  final String? photoUrl;

  AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
  });

  factory AppUser.fromMap(Map<String, dynamic> map, String id) {
    // Validate required fields — fail loudly instead of silently defaulting.
    if (id.isEmpty) {
      throw FormatException('AppUser.fromMap: "id" is required but empty.');
    }

    return AppUser(
      id: id,
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? '',
      role: map['role'] as String? ?? '',
      photoUrl: map['photo_url'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'name': name,
        'role': role,
        if (photoUrl != null) 'photo_url': photoUrl,
      };

  bool get isParent => role == 'parent';

  @override
  String toString() => 'AppUser(id: $id, email: $email, role: $role)';
}
