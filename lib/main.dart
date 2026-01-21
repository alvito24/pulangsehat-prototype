import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Core
import 'core/theme.dart';

// Providers
import 'providers/app_state.dart';

// Models
import 'models/medication.dart';

// Screens - Onboarding
import 'screens/onboarding/splash_screen.dart';
import 'screens/onboarding/login_screen.dart';
import 'screens/onboarding/role_selection_screen.dart';

// Screens - Patient
import 'screens/patient/camera_scan_screen.dart';
import 'screens/patient/processing_screen.dart';
import 'screens/patient/validation_screen.dart';
import 'screens/patient/task_detail_screen.dart';

// Screens - Report
import 'screens/report/pdf_preview_screen.dart';

// Navigation
import 'widgets/patient_navigation.dart';
import 'widgets/caregiver_navigation.dart';

void main() {
  runApp(const PulangSehatApp());
}

class PulangSehatApp extends StatelessWidget {
  const PulangSehatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AppState(),
      child: MaterialApp(
        title: 'PulangSehat',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/':
              return MaterialPageRoute(
                builder: (_) => const SplashScreen(),
              );
            case '/login':
              return MaterialPageRoute(
                builder: (_) => const LoginScreen(),
              );
            case '/role-selection':
              return MaterialPageRoute(
                builder: (_) => const RoleSelectionScreen(),
              );
            case '/patient-home':
              return MaterialPageRoute(
                builder: (_) => const PatientNavigation(),
              );
            case '/caregiver-home':
              return MaterialPageRoute(
                builder: (_) => const CaregiverNavigation(),
              );
            case '/camera-scan':
              return MaterialPageRoute(
                builder: (_) => const CameraScanScreen(),
              );
            case '/processing':
              return MaterialPageRoute(
                builder: (_) => const ProcessingScreen(),
              );
            case '/validation':
              return MaterialPageRoute(
                builder: (_) => const ValidationScreen(),
              );
            case '/task-detail':
              return MaterialPageRoute(
                builder: (_) => const TaskDetailScreen(),
                settings: settings,
              );
            case '/pdf-preview':
              return MaterialPageRoute(
                builder: (_) => const PdfPreviewScreen(),
              );
            default:
              return MaterialPageRoute(
                builder: (_) => const SplashScreen(),
              );
          }
        },
      ),
    );
  }
}
