import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'di/service_locator.dart';
import 'providers/auth_provider.dart';
import 'providers/student_provider.dart';
import 'providers/announcement_provider.dart';
import 'providers/message_provider.dart';
import 'providers/attendance_provider.dart';
import 'providers/homework_provider.dart';
import 'learning/provider.dart';
import 'math/providers/math_provider.dart';
import 'screens/login_screen.dart';
import 'widgets/app_shell.dart';
import 'repositories/announcement_repository.dart';
import 'repositories/attendance_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/homework_repository.dart';
import 'repositories/learning_repository.dart';
import 'repositories/message_repository.dart';
import 'repositories/student_repository.dart';
import 'services/auth_service.dart';
import 'services/supabase_service.dart';
import 'services/tts_service.dart';
import 'theme/aurora_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Register infrastructure (Hive, Connectivity, SupabaseService) before
  // any async init.
  registerInfrastructure();

  // Initialize DI container before any services are accessed.
  await setupServiceLocator();

  // Initialize Supabase via AuthService (which now owns Supabase init).
  await sl<AuthService>().initialize();

  // TTS is initialized lazily on first use — do NOT block startup.
  sl<TtsService>().speak('').catchError((_) {});

  runApp(const MBKParentPortalApp());
}

class MBKParentPortalApp extends StatelessWidget {
  const MBKParentPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // All providers now use constructor injection for testability.
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authRepository: sl<AuthRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => StudentProvider(
            studentRepository: sl<StudentRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AnnouncementProvider(
            announcementRepository: sl<AnnouncementRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => MessageProvider(
            messageRepository: sl<MessageRepository>(),
            supabaseService: sl<SupabaseService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AttendanceProvider(
            attendanceRepository: sl<AttendanceRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => HomeworkProvider(
            homeworkRepository: sl<HomeworkRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => LearningProvider(
            learningRepository: sl<LearningRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => MathProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'MBK Parent Portal',
        debugShowCheckedModeBanner: false,
        theme: auroraLightTheme(),
        darkTheme: auroraDarkTheme(),
        themeMode: ThemeMode.system,
        home: const SplashScreen(),
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final auth = context.read<AuthProvider>();
    await auth.tryAutoLogin();

    if (!mounted) return;

    if (auth.status == AuthStatus.authenticated) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/logo.png',
              width: 96,
              height: 96,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.school_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
