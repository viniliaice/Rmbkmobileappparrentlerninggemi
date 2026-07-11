import '../models/user.dart';
import '../services/auth_service.dart';

/// Abstract repository for authentication operations.
abstract class AuthRepository {
  Future<AppUser?> tryAutoLogin();
  Future<AppUser> login(String email, String password);
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthService _authService;

  AuthRepositoryImpl({required AuthService authService})
      : _authService = authService;

  @override
  Future<AppUser?> tryAutoLogin() => _authService.tryAutoLogin();

  @override
  Future<AppUser> login(String email, String password) =>
      _authService.login(email, password);

  @override
  Future<void> logout() => _authService.logout();
}
