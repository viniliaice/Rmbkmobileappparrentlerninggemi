import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mbk_parent_portal/cache/hive_cache.dart';
import 'package:mbk_parent_portal/di/service_locator.dart';
import 'package:mbk_parent_portal/repositories/auth_repository.dart';
import 'package:mbk_parent_portal/repositories/student_repository.dart';
import 'package:mbk_parent_portal/repositories/learning_repository.dart';
import 'package:mbk_parent_portal/repositories/message_repository.dart';
import 'package:mbk_parent_portal/repositories/announcement_repository.dart';
import 'package:mbk_parent_portal/repositories/attendance_repository.dart';
import 'package:mbk_parent_portal/repositories/homework_repository.dart';
import 'package:mbk_parent_portal/services/supabase_service.dart';
import 'package:mbk_parent_portal/services/auth_service.dart';
import 'package:mbk_parent_portal/services/tts_service.dart';
import 'package:mbk_parent_portal/utils/connectivity_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Reset GetIt between tests
  tearDown(() async {
    await GetIt.I.reset();
  });

  group('Service Locator', () {
    test('registers all infrastructure', () {
      registerInfrastructure();
      // Inject test path so HiveCache.initialize() doesn't need path_provider.
      GetIt.I<HiveCache>().testInitPath =
          '${Directory.systemTemp.path}/test_hive_di';
      expect(GetIt.I.isRegistered<HiveCache>(), true);
      expect(GetIt.I.isRegistered<ConnectivityManager>(), true);
    });

    test('registers all services and repositories', () async {
      registerInfrastructure();
      GetIt.I<HiveCache>().testInitPath =
          '${Directory.systemTemp.path}/test_hive_di2';
      await setupServiceLocator();

      expect(GetIt.I.isRegistered<SupabaseService>(), true);
      expect(GetIt.I.isRegistered<TtsService>(), true);
      expect(GetIt.I.isRegistered<AuthService>(), true);

      expect(GetIt.I.isRegistered<AuthRepository>(), true);
      expect(GetIt.I.isRegistered<StudentRepository>(), true);
      expect(GetIt.I.isRegistered<LearningRepository>(), true);
      expect(GetIt.I.isRegistered<MessageRepository>(), true);
      expect(GetIt.I.isRegistered<AnnouncementRepository>(), true);
      expect(GetIt.I.isRegistered<AttendanceRepository>(), true);
      expect(GetIt.I.isRegistered<HomeworkRepository>(), true);
    });

    test('returns same singleton instances', () async {
      registerInfrastructure();
      GetIt.I<HiveCache>().testInitPath =
          '${Directory.systemTemp.path}/test_hive_di3';
      await setupServiceLocator();

      final a = GetIt.I<SupabaseService>();
      final b = GetIt.I<SupabaseService>();
      expect(identical(a, b), true);

      final c = GetIt.I<AuthRepository>();
      final d = GetIt.I<AuthRepository>();
      expect(identical(c, d), true);
    });
  });
}
