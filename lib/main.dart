import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:smart_task_manager_pro/models/task_model.dart';
import 'package:smart_task_manager_pro/providers/theme_provider.dart';
import 'package:smart_task_manager_pro/providers/task_provider.dart';
import 'package:smart_task_manager_pro/providers/auth_provider.dart';
import 'package:smart_task_manager_pro/providers/planner_provider.dart';
import 'package:smart_task_manager_pro/services/notification_service.dart';
import 'package:smart_task_manager_pro/services/voice_service.dart';
import 'package:smart_task_manager_pro/services/backup_service.dart';
import 'package:smart_task_manager_pro/services/storage_service.dart';
import 'package:smart_task_manager_pro/screens/splash_screen.dart';
import 'package:smart_task_manager_pro/screens/onboarding_screen.dart';
import 'package:smart_task_manager_pro/screens/login_screen.dart';
import 'package:smart_task_manager_pro/screens/signup_screen.dart';
import 'package:smart_task_manager_pro/screens/main_screen.dart';
import 'package:smart_task_manager_pro/screens/home_screen.dart';
import 'package:smart_task_manager_pro/screens/task_list_screen.dart';
import 'package:smart_task_manager_pro/screens/add_task_screen.dart';
import 'package:smart_task_manager_pro/screens/dashboard_screen.dart';
import 'package:smart_task_manager_pro/screens/ai_screen.dart';
import 'package:smart_task_manager_pro/screens/profile_screen.dart';
import 'package:smart_task_manager_pro/screens/settings_screen.dart';
import 'package:smart_task_manager_pro/screens/theme_settings_screen.dart';
import 'package:smart_task_manager_pro/screens/voice_settings_screen.dart';
import 'package:smart_task_manager_pro/screens/backup_screen.dart';
import 'package:smart_task_manager_pro/screens/planner_onboarding_screen.dart';
import 'package:smart_task_manager_pro/screens/planner_dashboard_screen.dart';
import 'package:smart_task_manager_pro/screens/planner_focus_screen.dart';
import 'package:smart_task_manager_pro/screens/planner_reports_screen.dart';
import 'package:smart_task_manager_pro/screens/planner_settings_screen.dart';
import 'package:smart_task_manager_pro/core/constants/route_names.dart';
import 'package:timezone/data/latest.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Initialize Hive ──────────────────────────────────────────────────
  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasks');
  final settingsBox = await Hive.openBox('settings');
  await StorageService().migrateLegacySettingsForCurrentUser();

  // ── Pre-open the user-specific Hive task box if user is logged in ────
  final userEmail = settingsBox.get('userEmail');
  if (userEmail != null && userEmail.toString().isNotEmpty) {
    final boxName =
        'tasks_${userEmail.toString().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}';
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox<Task>(boxName);
    }
  }
  // Use platform text fonts so startup does not depend on external font downloads.
  // ── Initialize services ──────────────────────────────────────────────
  tz.initializeTimeZones();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, ThemeProvider>(
          create: (_) => ThemeProvider(),
          update: (_, auth, theme) {
            theme!.updateUser(auth.userEmail);
            return theme;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, PlannerProvider>(
          create: (_) => PlannerProvider(),
          update: (_, auth, planner) {
            planner!.updateUser(auth.userEmail);
            return planner;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, TaskProvider>(
          create: (_) => TaskProvider(),
          update: (_, auth, taskProvider) {
            taskProvider!.updateUser(auth.userEmail);
            return taskProvider;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );

  // Platform plugins must not hold up the first Flutter frame. In CI and on
  // devices without a configured TTS engine, these calls can take much longer
  // than app startup. Start them after the UI is mounted instead.
  unawaited(NotificationService().init());
  unawaited(VoiceService().init());
  unawaited(BackupService().runAutoBackupIfDue());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    // Wait for theme to fully load from Hive before building UI
    // This prevents the flash of wrong theme on startup.
    if (!themeProvider.isLoaded) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Color(0xFF0F172A),
          body: Center(
            child: CircularProgressIndicator(color: Colors.blueAccent),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Smart Task Manager Pro',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.themeData,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        // Scale app text globally, including widgets with explicit styles,
        // while retaining the operating system's accessibility scaling.
        final platformScale = mediaQuery.textScaler.scale(14) / 14;
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(
              platformScale * themeProvider.fontSize,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      initialRoute: RouteNames.splash,
      routes: {
        RouteNames.splash: (_) => const SplashScreen(),
        RouteNames.onboarding: (_) => const OnboardingScreen(),
        RouteNames.login: (_) => const LoginScreen(),
        RouteNames.signup: (_) => const SignupScreen(),
        RouteNames.main: (_) => const MainScreen(),
        RouteNames.home: (_) => const HomeScreen(),
        RouteNames.taskList: (_) => const TaskListScreen(),
        RouteNames.addTask: (_) => const AddTaskScreen(),
        RouteNames.editTask: (context) => AddTaskScreen(
              task: ModalRoute.of(context)?.settings.arguments as Task?,
            ),
        RouteNames.dashboard: (_) => const DashboardScreen(),
        RouteNames.ai: (_) => const AIScreen(),
        RouteNames.profile: (_) => const ProfileScreen(),
        RouteNames.settings: (_) => const SettingsScreen(),
        RouteNames.themeSettings: (_) => const ThemeSettingsScreen(),
        RouteNames.voiceSettings: (_) => const VoiceSettingsScreen(),
        RouteNames.backup: (_) => const BackupScreen(),
        RouteNames.plannerOnboarding: (_) => const PlannerOnboardingScreen(),
        RouteNames.plannerDashboard: (_) => const PlannerDashboardScreen(),
        RouteNames.plannerFocus: (_) => const PlannerFocusScreen(),
        RouteNames.plannerReports: (_) => const PlannerReportsScreen(),
        RouteNames.plannerSettings: (_) => const PlannerSettingsScreen(),
      },
    );
  }
}
