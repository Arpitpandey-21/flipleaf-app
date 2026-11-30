class AuthUser {
  const AuthUser({
    required this.username,
    required this.email,
    required this.role,
  });

  final String username;
  final String email;
  final String role;

  bool get isCreator => role == 'ROLE_CREATOR' || role == 'ROLE_ADMIN';

  bool get isAdmin => role == 'ROLE_ADMIN';

  String get displayHandle => username.isNotEmpty ? '@$username' : 'Reader';

  String get initial =>
      username.isNotEmpty ? username[0].toUpperCase() : 'R';

  String get roleLabel {
    switch (role) {
      case 'ROLE_ADMIN':
        return 'Admin';
      case 'ROLE_CREATOR':
        return 'Creator';
      default:
        return 'Reader';
    }
  }
}
