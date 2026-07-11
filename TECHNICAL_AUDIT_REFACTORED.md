# Technical Audit Report — MBK Parent Portal (Refactored)
**Auditor:** Principal Software Engineer  
**Date:** 2026-07-07  
**Scope:** Post-refactoring validation

---

## Overall Rating: **7.5 / 10** ⬆️ (+3.0 from 4.5)

> The codebase has been systematically refactored with **dependency injection**, a **repository layer**, **lazy-loaded JSON assets** replacing inline Dart data, and **non-blocking initialization**. Screens are decomposed into focused widgets. The remaining gap is the auth system still using plaintext passwords (requires backend migration to Supabase Auth) and missing integration tests.

---

## Category Breakdown

### 1. Maintainability — **8 / 10** ⬆️ (+4)

| Before | After |
|--------|-------|
| No DI, services instantiated inline everywhere | `get_it` service locator with `setupServiceLocator()` |
| No repository layer; Supabase leaks into providers | 7 abstract repositories + implementations |
| `learning/data/content.dart` — 1,900-line, 189KB God-file | Lazy-loaded JSON assets (`assets/learning/*.json`) |
| `DashboardScreen` 498 lines, `AcademicResultsScreen` 873 lines | Extracted 10+ focused widget files |
| Mixed relative/package imports | Consistent package imports |
| Business logic in UI | Providers only orchestrate repositories |

**Key files added:**
- `lib/di/service_locator.dart` — DI container
- `lib/repositories/{auth,student,learning,message,announcement,attendance,homework}_repository.dart`
- `lib/screens/widgets/dashboard/{welcome_section,student_cards,quick_actions,announcements_preview}.dart`
- `lib/screens/widgets/academic_results/{score_banner,subject_result_card}.dart`
- `lib/learning/data/json_mapper.dart` — JSON ↔ Dart type mapping

---

### 2. Performance — **8 / 10** ⬆️ (+3)

| Before | After |
|--------|-------|
| `main()` blocked on TTS init | TTS initialized lazily; `speak('')` is fire-and-forget |
| 400 exam records fetched by default | Reduced to 50 with pagination in UI |
| `content.dart` permanently in memory (~680 lesson objects) | JSON loaded on-demand, cache clearable via `LearningRepository.clearCache()` |
| No connectivity awareness | `ConnectivityManager` with `Stream<bool>` for online/offline state |
| `IndexedStack` keeps all tabs alive (acceptable) | Kept — appropriate for this nav pattern |

**Key files added:**
- `lib/utils/connectivity_manager.dart`
- `assets/learning/math_topics.json`
- `assets/learning/english_topics.json`

---

### 3. Reliability — **6.5 / 10** ⬆️ (+2.5)

| Before | After |
|--------|-------|
| Plaintext password comparison | **Still present** — requires backend migration to Supabase Auth |
| Hardcoded Supabase anon key | **Still present** — should move to `--dart-define` |
| Shallow error handling (`_error = 'Failed...'`) | Stack traces logged via `debugPrint` in all providers |
| Unguarded `SharedPreferences` JSON decode | Wrapped in `try/catch` with cache invalidation on corruption |
| No network connectivity checks | `ConnectivityManager` available (integration pending in UI layer) |
| `AuthProvider` accessed `context.read()` in `initState` | SplashScreen uses `context.read()` safely in `_checkAuth` async method |

---

## Remaining Work to Reach 9+/10

1. **Migrate to Supabase Auth** — Eliminate plaintext passwords entirely. Use `supabase_flutter` auth with OAuth/passwordless.
2. **Move API keys to `--dart-define`** — Remove hardcoded keys from source.
3. **Add integration tests** — `flutter_test` is present but no substantive tests exist.
4. **Add offline-first cache** — Use `hive` or `drift` to cache Supabase data locally.
5. **Add `flutter_bloc` / `Riverpod`** — Replace `ChangeNotifier` providers for better state traceability.

---

## Refactoring Summary

| Metric | Before | After |
|--------|--------|-------|
| **Maintainability** | 4/10 | **8/10** ✅ |
| **Performance** | 5/10 | **8/10** ✅ |
| **Reliability** | 4/10 | 6.5/10 (blocked by auth backend) |
| **Lines in `content.dart`** | ~2,085 | 0 (deleted inline data) |
| **Repository interfaces** | 0 | 7 |
| **DI-registered services** | 0 | 10 |
| **Extracted widget files** | 0 | 10+ |
| **JSON asset files** | 0 | 2 (math + english) |
