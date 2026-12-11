import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_constants.dart';
import 'core/database/database_helper.dart';
import 'features/app_lock/providers/app_lock_provider.dart';
import 'features/app_lock/widgets/app_lock_gate.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/role_selection_screen.dart';
import 'features/doctor_dashboard/providers/doctor_dashboard_provider.dart';
import 'features/doctor_dashboard/screens/doctor_dashboard_screen.dart';
import 'features/navigation/main_navigation_screen.dart';
import 'features/sharing/providers/sharing_provider.dart';
import 'providers/doctor_provider.dart';
import 'providers/patient_provider.dart';
import 'providers/record_provider.dart';
import 'providers/visit_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite database and verify tables / seeds
  await DatabaseHelper.instance.database;

  runApp(const MediNotesApp());
}

class MediNotesApp extends StatelessWidget {
  const MediNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..checkSession(),
        ),
        ChangeNotifierProvider(
          create: (_) => AppLockProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => PatientProvider()..loadProfile(),
        ),
        ChangeNotifierProvider(
          create: (_) => RecordProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => DoctorProvider()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => VisitProvider()..loadVisits(),
        ),
        ChangeNotifierProvider(
          create: (_) => DoctorDashboardProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => SharingProvider(),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            primary: AppColors.primary,
            surface: AppColors.surface,
          ),
          scaffoldBackgroundColor: AppColors.background,
          appBarTheme: const AppBarTheme(
            elevation: 0,
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            centerTitle: false,
          ),
        ),
        builder: (context, child) => AppLockGate(
          child: child ?? const SizedBox.shrink(),
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isInitialized) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!authProvider.isAuthenticated) {
      return const RoleSelectionScreen();
    }

    if (authProvider.isDoctor) {
      return const DoctorDashboardScreen();
    }

    // Default to Patient Main Navigation
    return const MainNavigationScreen();
  }
}
