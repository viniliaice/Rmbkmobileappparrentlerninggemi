/// Custom exception for authentication errors.
///
/// Provides user-friendly messages that do not leak internal details
/// (e.g. whether an email exists or not).
class AuthException implements Exception {
  final String message;
  final String? code;

  const AuthException(this.message, {this.code});

  @override
  String toString() => message;
}
