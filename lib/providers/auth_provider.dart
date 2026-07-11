import 'package:flutter/material.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_exception.dart';

enum AuthStatus { uninitialized, authenticated, unauthenticated, loading }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  /// Constructor injection — the repository is provided via DI,
  /// making this class testable with a mock repository.
  AuthProvider({required AuthRepository authRepository})
      : _authRepository = authRepository;

  AuthStatus _status = AuthStatus.uninitialized;
  AppUser? _user;
  String? _error;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  String? get error => _error;

  Future<void> tryAutoLogin() async {
    final savedUser = await _authRepository.tryAutoLogin();
    if (savedUser != null) {
      _user = savedUser;
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _status = AuthStatus.loading;
    _error = null;
    notifyListeners();

    try {
      final user = await _authRepository.login(email, password);
      _user = user;
      _status = AuthStatus.authenticated;
    } on AuthException catch (e) {
      _error = e.message;
      _status = AuthStatus.unauthenticated;
    } catch (e, stackTrace) {
      debugPrint('LOGIN_ERROR: $e');
      debugPrint(stackTrace.toString());
      _error = 'Login failed. Please try again.';
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    await _authRepository.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
