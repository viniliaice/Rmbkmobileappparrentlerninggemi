import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sp;

import '../constants/app_constants.dart';
import '../models/user.dart';
import 'auth_exception.dart';

/// Handles authentication via Supabase Auth.
///
/// **Security improvements over the previous implementation:**
/// - Passwords are never fetched from the database — Supabase Auth
///   handles hashing (bcrypt) and verification server-side.
/// - Built-in rate limiting protects against brute-force attacks.
/// - Session tokens (JWTs) are used instead of storing raw credentials.
/// - RLS policies on the `profiles` table ensure users can only read
///   their own data.
class AuthService {
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _sessionKey = 'auth_session_persist';

  /// Initializes Supabase with credentials from compile-time defines.
  Future<void> initialize() async {
    AppConstants.validate();
    await sp.Supabase.initialize(
      url: AppConstants.supabaseUrl,
      publishableKey: AppConstants.supabaseAnonKey,
      realtimeClientOptions: const sp.RealtimeClientOptions(
        eventsPerSecond: 10,
      ),
    );
  }

  sp.SupabaseClient get _client => sp.Supabase.instance.client;

  // ── Authentication ──────────────────────────────────────────────

  /// Authenticates via Supabase Auth (server-side bcrypt hashing,
  /// rate limiting, and session management built-in).
  Future<AppUser> login(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AuthException('Login failed. Please try again.');
      }

      // Fetch the role from the profiles table (NO password column).
      // RLS ensures only the authenticated user's own row is readable.
      final profile = await _fetchProfile(user.id);
      final role = profile.role;

      if (role != 'parent') {
        await _client.auth.signOut();
        throw const AuthException(
          'Access denied. Only parents can use this app.',
        );
      }

      await _persistSession(response.session);
      return profile;
    } on sp.AuthException catch (e) {
      debugPrint('LOGIN_AUTH_ERROR: ${e.message} (code: ${e.statusCode})');
      throw _mapSupabaseAuthError(e);
    } on AuthException catch (e) {
      debugPrint('LOGIN_EXCEPTION: ${e.message}');
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('LOGIN_UNKNOWN_ERROR: $e');
      debugPrint(stackTrace.toString());
      throw const AuthException('Login failed. Please try again.');
    }
  }

  /// Attempts to restore a previously persisted session.
  Future<AppUser?> tryAutoLogin() async {
    try {
      final raw = await _secureStorage.read(key: _sessionKey);
      if (raw == null) return null;

      final response = await _client.auth.recoverSession(raw);
      final user = response.user;
      if (user == null) return null;

      final profile = await _fetchProfile(user.id);
      if (profile.role != 'parent') {
        await _client.auth.signOut();
        return null;
      }

      await _persistSession(response.session);
      return profile;
    } catch (_) {
      // Corrupted or expired session — clean up and require fresh login.
      await _clearSession();
      return null;
    }
  }

  /// Signs the user out and clears persisted session data.
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Best-effort: clear local state even if server sign-out fails.
    }
    await _clearSession();
  }

  // ── Profile fetching ────────────────────────────────────────────

  /// Fetches the authenticated user's profile from the `profiles` table.
  ///
  /// Looks up by `auth_id` (Supabase Auth UUID) but returns the profile's
  /// business text `id` as the user identity, since all other tables reference
  /// `profiles.id`.
  Future<AppUser> _fetchProfile(String userId) async {
    var data = await _client
        .from('profiles')
        .select('id, auth_id, name, email, role, photo_url')
        .eq('auth_id', userId)
        .maybeSingle();

    if (data == null) {
      final authUser = _client.auth.currentUser;
      if (authUser == null) {
        throw const AuthException('User profile not found.');
      }
      // Note: role is assigned securely server-side or via trigger/default.
      // We do not submit client-controlled roles.
      await _client.from('profiles').insert({
        'auth_id': userId,
        'id': userId, // Fallback: default business ID to the UUID
        'email': authUser.email ?? '',
        'name': authUser.userMetadata?['name'] ?? authUser.email ?? 'User',
      });
      data = await _client
          .from('profiles')
          .select('id, auth_id, name, email, role, photo_url')
          .eq('auth_id', userId)
          .maybeSingle();
      if (data == null) {
        throw const AuthException('User profile not found.');
      }
    }

    return AppUser.fromMap(data, data['id'] as String);
  }

  // ── Session persistence ─────────────────────────────────────────

  Future<void> _persistSession(sp.Session? session) async {
    if (session == null) return;
    await _secureStorage.write(
      key: _sessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  Future<void> _clearSession() async {
    await _secureStorage.delete(key: _sessionKey);
  }

  // ── Error mapping ───────────────────────────────────────────────

  /// Maps Supabase Auth errors to user-friendly messages that do not
  /// leak information (e.g. whether an email exists in the system).
  AuthException _mapSupabaseAuthError(sp.AuthException e) {
    final msg = e.message.toLowerCase();

    if (msg.contains('invalid login credentials')) {
      return const AuthException('Invalid email or password.');
    }
    if (msg.contains('email not confirmed')) {
      return const AuthException('Please verify your email first.');
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return const AuthException(
        'Too many attempts. Please try again later.',
      );
    }
    if (msg.contains('network') || msg.contains('connection')) {
      return const AuthException(
        'Network error. Please check your connection.',
      );
    }

    return const AuthException('Login failed. Please try again.');
  }
}
