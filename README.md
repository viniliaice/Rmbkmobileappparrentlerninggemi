# 🏫 Parent Portal — Interactive Learning & QA Suite

Welcome to the **Parent Portal** mobile application. This repository is built using the Flutter SDK and features a state-of-the-art **Interactive Learning Flow Engine** powered by Lottie + Flame and local persistence background sync outboxes.

---

## 📋 Table of Contents
1. [Required Versions & Configuration](#required-versions--configuration)
2. [Database & Supabase Setup](#database--supabase-setup)
3. [Running the Application](#running-the-application)
4. [Running Tests & Quality Gates](#running-tests--quality-gates)
5. [Curriculum Validation](#curriculum-validation)
6. [Release Builds](#release-builds)
7. [Adding a New Lesson / Activity](#adding-a-new-lesson--activity)

---

## 📌 Required Versions & Configuration
*   **Flutter SDK:** `3.24.0` (pinned inside `.fvmrc`)
*   **Dart SDK:** `^3.5.0`
*   **Dependencies:** Flame `1.35.x`, Lottie `3.3.x`, Supabase Flutter `2.15.x`

To ensure environment consistency, we recommend using **FVM** (Flutter Version Manager):
```bash
fvm use
```

---

## 🗄️ Database & Supabase Setup
This application utilizes Supabase for authentication, profile contracts, and student progress synchronization.

1.  **Initialize Database Schema:** Apply the migration scripts located in `supabase/migrations/` to set up security policies, RLS boundaries, and profile tables.
2.  **Parent-Restricted RLS:** Make sure that the `profiles` table maps `profiles.id` to `auth.uid()` and restricts modification of child profiles using parent security tokens.
3.  **Authentication Trigger:** Enable database triggers so that registering a user automatically provisions a corresponding entry in the security profiles schema.

---

## 🚀 Running the Application
To run the app in debug mode on your connected simulator/device:
```bash
flutter run
```

---

## 🧪 Running Tests & Quality Gates
This codebase enforces absolute test coverage and static analyzer rules.

To run all unit and widget tests:
```bash
flutter test
```

### Automated Accessibility Tests
Accessibility testing is verified inside `test/accessibility_verification_test.dart` and asserts:
- Focus targets match the minimum 48x48 focus box.
- Up/Down semantic button alternatives exist so that motor-impaired learners can complete ordering activities without dragging.
- Large text scaling (200%) executes without layout clipping or rendering overflows.

---

## 📋 Curriculum Validation
The application features a strict, deterministic curriculum validator auditing **all 280 lessons and 1,120 activities** across math and English topics. It asserts unique IDs, correct choice presence, matching-pair formats, and logical sequence parameters.

To run the validator in unit tests:
```bash
flutter test test/curriculum_validator_test.dart
```

---

## 📦 Release Builds
To compile a production release build for Android or iOS:

```bash
# Android App Bundle (AAB) with production release signing
flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols

# iOS IPA Archive
flutter build ipa --release
```

---

## ✍️ Adding a New Lesson / Activity
All curriculum content is completely data-driven and versioned. Adding or modifying lessons requires **zero navigation changes** or screen additions:

### Step 1: Add Content Data
Open `lib/learning/data/content_math.dart` or `lib/learning/data/content_english.dart` and declare your new lesson inside the corresponding topic using the fluent factories `L` and `A`:

```dart
L('my_new_lesson_id', 'My Lesson Title', 'Learning Objective Subtitle', 'Pedagogical Explanation Text', 'Badge Label', '🏆', activities: [
  A.mc('my_act_1', 'Choose the correct answer:', 'Hint text...', ['Option A', 'Option B', 'Option C', 'Option D'], 'Option A'),
])
```

### Step 2: Validate Content
Run the deterministic validator script. If there are any duplicate IDs, missing options, or misconfigured pairs, it will immediately fail with an actionable warning:
```bash
flutter test test/curriculum_validator_test.dart
```
Once it passes, your new lesson is automatically integrated and unlocked sequentially on the Topic Screen!

---

## 🛡️ One Canonical Verification Command
We provide an automated bash script that executes all formatting, analysis, tests, and curriculum validation gates under a single execution:

```bash
./tool/verify.sh
```
This is the same command used by our CI build pipelines.
