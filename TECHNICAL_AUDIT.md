# Technical Audit Report — MBK Parent Portal
**Auditor:** Principal Software Engineer  
**Date:** 2026-07-07  
**Scope:** Full Flutter codebase (`lib/`, `pubspec.yaml`, services, providers, screens)

---

## Overall Rating: **4.5 / 10**

> The app demonstrates solid UI craftsmanship and a clear feature set, but it is undermined by **critical security vulnerabilities** (plaintext password storage, hardcoded API keys), **poor separation of concerns** in the data layer, and **inconsistent error-handling hygiene** that will make production debugging painful.

---

## Category Ratings

### 1. Maintainability — **4 / 10**

**Strengths:**
- Consistent custom widget system (`AuroraCard`, `AuroraBackground`, etc.).
- Clean theming abstraction (`aurora_theme.dart`).
- Responsive layout handling (desktop vs. mobile nav).

**Weaknesses:**
- **`lib/learning/data/content.dart` is a 1,900-line, 189KB God-file** containing all curriculum data as inline Dart objects. Any content update requires a full app rebuild and redeploy. This should be JSON assets or a CMS feed.
- **No dependency injection.** Services are instantiated directly inside providers (`final AuthService _authService = AuthService();`), making unit testing nearly impossible.
- **Mixed import conventions** — some files use package imports (`package:mbk_parent_portal/...`), others use relative imports (`../services/...`).
- **Screens are bloated** with business logic. `DashboardScreen` (498 lines), `AcademicResultsScreen` (873 lines), and `AppShell` (501 lines) mix UI, animation controllers, data orchestration, and navigation.
- **No repository pattern** — `SupabaseService` is both a raw client wrapper and a data access layer, leaking Supabase-specific semantics throughout the provider layer.

### 2. Performance — **5 / 10**

**Strengths:**
- Pagination exists for messages (`range`) and announcements.
- `IndexedStack` is used in `AppShell` to preserve tab state.
- `Future.wait` is used in `StudentProvider.loadStudentData` to parallelize exam and comment fetching.

**Weaknesses:**
- **`main()` blocks on TTS initialization** before `runApp`. If `flutter_tts` hangs, the app never launches. TTS should be lazy-initialized on first use.
- **`learning/data/content.dart` bloats the binary** with ~680 lesson objects kept permanently in memory. Moving this to lazy-loaded JSON would reduce startup RAM by several MB.
- **Default fetch of 400 exam records** (`_examDefaultEnd = 399`) is excessive for a mobile client. This should be paginated with user-driven "load more."
- **No image caching strategy** — `Image.asset` in `SplashScreen` has no explicit cache width/height, and network images (if used later) would not be cached.
- **Realtime subscriptions are never re-established** after network drops. The `MessageProvider` subscribes once in `initState` with no reconnect logic.

### 3. Reliability — **4 / 10**

**Strengths:**
- `mounted` checks are present in most async UI callbacks.
- `MessageProvider` implements optimistic UI updates with rollback on `markRead` failure.
- `TtsService` has retry logic and graceful degradation on init failure.

**Weaknesses:**
- **Plaintext password comparison** in `AuthService.login` (`storedPassword != password`). Passwords should never be stored or compared in plaintext. Use bcrypt/Argon2 hashing server-side.
- **Hardcoded Supabase anon key** in `app_constants.dart`. This key is now public in source control and can be used to access the project.
- **Error handling is shallow.** Most providers catch exceptions and set `_error = 'Failed to load X.'` with no logging, no retry strategy, and no differentiation between network, auth, and server errors.
- **`SharedPreferences` reads are unguarded.** Corrupted JSON in `LearningProvider` or `MathProvider` will crash the app on startup (no try/catch around `jsonDecode`).
- **No network connectivity checks** before Supabase calls, leading to poor UX on offline devices.
- **`AuthProvider` accesses `context.read()` in `initState`** of `SplashScreen`. If the widget tree rebuilds before `_checkAuth` completes, this can throw.
- **Message IDs are client-generated** using `DateTime.now().microsecondsSinceEpoch`, which is not guaranteed unique under rapid-fire sends and can collide.

---

## Top 3 Critical Refactoring Priorities

### 🔴 P1 — Fix Authentication Security (Immediate)
The current auth system stores and compares passwords in plaintext. This is a **data breach waiting to happen** and likely violates privacy regulations (GDPR, COPPA). Move to Supabase Auth with server-side hashing, or at minimum hash passwords with `bcrypt` before storage and comparison.

### 🔴 P2 — Extract Learning Content to Assets/CMS
`learning/data/content.dart` is unmaintainable at 1,900+ lines. Content updates require engineering time and app store releases. Extract lessons to JSON files in `assets/` (or better, a remote CMS) and deserialize them at runtime.

### 🟡 P3 — Introduce a Repository Layer + Dependency Injection
Create abstract repositories (`IStudentRepository`, `IAuthRepository`) and inject them via `Provider` or `get_it`. This decouples the UI from Supabase, enables mocking for tests, and prevents the service locator anti-pattern currently scattered through every provider.

---

## Refactoring Code Snippet (P1 — Auth Security)

**Current (Vulnerable):**
```dart
// lib/services/auth_service.dart
Future<AppUser> login(String email, String password) async {
  final profile = await _supabaseService.getUserByEmail(email);
  if (profile == null) {
    throw AuthException('User not found with this email.');
  }

  final storedPassword = profile['password'] as String? ?? '';
  if (storedPassword != password) {          // ❌ PLAINTEXT COMPARISON
    throw AuthException('Invalid password.');
  }
  // ...
}
```

**Improved (Server-Hashed with Constant-Time Comparison):**
```dart
import 'package:crypto/crypto.dart';
import 'dart:convert';

class AuthService {
  final SupabaseService _supabaseService;
  AuthService(this._supabaseService);        // ✅ Injected, testable

  Future<AppUser> login(String email, String password) async {
    final profile = await _supabaseService.getUserByEmail(email);
    if (profile == null) {
      // Mitigate timing attacks: still hash the password before failing
      _dummyHash(password);
      throw AuthException('Invalid credentials.'); // ✅ Generic message
    }

    final passwordHash = profile['password_hash'] as String?;
    final salt = profile['salt'] as String?;
    if (passwordHash == null || salt == null) {
      _dummyHash(password);
      throw AuthException('Invalid credentials.');
    }

    final computedHash = _hashPassword(password, salt);
    if (!_secureCompare(computedHash, passwordHash)) {
      throw AuthException('Invalid credentials.');
    }

    final user = AppUser.fromMap(profile, profile['id'] as String);
    await _saveUser(user);
    return user;
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString(); // Prefer bcrypt/Argon2 in production
  }

  void _dummyHash(String password) => _hashPassword(password, 'dummy-salt');

  bool _secureCompare(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}
```

> **Note:** The *correct* fix is to migrate to **Supabase Auth** (or Firebase Auth) so that password hashing, salting, and breach detection are handled by the identity provider, and the mobile client never sees a password field at all.

---

## Honorable Mentions (Lower Priority)
- **Add `flutter_bloc` or `Riverpod`** to replace the hand-rolled `ChangeNotifier` providers and eliminate the `notifyListeners()` spam.
- **Add `connectivity_plus`** and cache layers (e.g., `hive` or `drift`) for offline-first data.
- **Move API keys to `--dart-define`** or a `.env` file excluded from version control.
- **Add integration tests** — currently only `flutter_test` is in dev dependencies with no test files of substance.
