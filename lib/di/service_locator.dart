import 'package:get_it/get_it.dart';
import '../cache/hive_cache.dart';
import '../repositories/auth_repository.dart';
import '../repositories/student_repository.dart';
import '../repositories/learning_repository.dart';
import '../repositories/progress_repository.dart';
import '../repositories/message_repository.dart';
import '../repositories/announcement_repository.dart';
import '../repositories/attendance_repository.dart';
import '../repositories/homework_repository.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../services/tts_service.dart';
import '../utils/connectivity_manager.dart';

final GetIt sl = GetIt.instance;

/// Initializes the service locator with all dependencies.
/// Call this before `runApp()`.
Future<void> setupServiceLocator() async {
  // Core infrastructure (already registered by registerInfrastructure).
  await sl<HiveCache>().initialize();
  sl<ConnectivityManager>().initialize();

  // Services (singletons)
  sl.registerLazySingleton<AuthService>(() => AuthService());
  sl.registerLazySingleton<TtsService>(() => TtsService());

  // Repositories (singletons) — all receive dependencies via constructor.
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(authService: sl<AuthService>()),
  );
  sl.registerLazySingleton<StudentRepository>(
    () => StudentRepositoryImpl(
      supabaseService: sl<SupabaseService>(),
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
  sl.registerLazySingleton<LearningRepository>(
    () => LearningRepositoryImpl(),
  );
  sl.registerLazySingleton<ProgressRepository>(
    () => ProgressRepositoryImpl(
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
  sl.registerLazySingleton<MessageRepository>(
    () => MessageRepositoryImpl(
      supabaseService: sl<SupabaseService>(),
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
  sl.registerLazySingleton<AnnouncementRepository>(
    () => AnnouncementRepositoryImpl(
      supabaseService: sl<SupabaseService>(),
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
  sl.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(
      supabaseService: sl<SupabaseService>(),
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
  sl.registerLazySingleton<HomeworkRepository>(
    () => HomeworkRepositoryImpl(
      supabaseService: sl<SupabaseService>(),
      cache: sl<HiveCache>(),
      connectivity: sl<ConnectivityManager>(),
    ),
  );
}

/// Pre-registers infrastructure singletons that must exist before setup.
void registerInfrastructure() {
  sl.registerSingleton<HiveCache>(HiveCache());
  sl.registerSingleton<ConnectivityManager>(ConnectivityManager());
  // SupabaseService is a singleton but doesn't need infrastructure init.
  sl.registerLazySingleton<SupabaseService>(() => SupabaseService());
}
