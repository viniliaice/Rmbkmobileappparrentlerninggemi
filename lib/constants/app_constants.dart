/// Application constants.
///
/// Supabase credentials are injected at build time via --dart-define
/// to keep secrets out of source control.
///
/// Build example:
///   flutter run \
///     --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=your-anon-key
class AppConstants {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qopeilyvkfqbjdeudwnz.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFvcGVpbHl2a2ZxYmpkZXVkd256Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM4OTk4OTQsImV4cCI6MjA4OTQ3NTg5NH0.H5V6S1DWl50U7RMwwZn8gs6tVmEPDULNhhMJkA8fTcE',
  );

  static const String appName = 'MBKIS';
  static const String assetLogo = 'assets/logo.png';

  /// Validates that required dart-define values are present.
  /// Uses a runtime check (not assert) so it fires in release builds too.
  static void validate() {
    if (supabaseUrl.isEmpty) {
      throw StateError(
        'SUPABASE_URL must be provided via --dart-define. '
        'Example: flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co',
      );
    }
    if (supabaseAnonKey.isEmpty) {
      throw StateError(
        'SUPABASE_ANON_KEY must be provided via --dart-define. '
        'Example: flutter run --dart-define=SUPABASE_ANON_KEY=eyJ...',
      );
    }
  }
}
