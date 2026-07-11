/// Centralized App Configuration
/// 
/// All secrets injected via --dart-define
/// Example:
/// flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
class AppConfig {
  const AppConfig._();

  // --- Supabase ---
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  // --- App ---
  static const appName = 'MBK Parent Portal';
  static const assetLogo = 'assets/logo.png';

  // --- Feature flags ---
  static const enableOfflineCache = true;
  static const examPageSize = 50;
  static const messagePageSize = 30;
  static const announcementPageSize = 30;

  // --- Timeouts ---
  static const apiTimeout = Duration(seconds: 15);

  static void validate() {
    if (supabaseUrl.isEmpty) {
      throw StateError(
        'SUPABASE_URL must be provided via --dart-define.\n'
        'Example: flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co',
      );
    }
    if (supabaseAnonKey.isEmpty) {
      throw StateError(
        'SUPABASE_ANON_KEY must be provided via --dart-define.\n'
        'Example: flutter run --dart-define=SUPABASE_ANON_KEY=eyJ...',
      );
    }
  }

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
