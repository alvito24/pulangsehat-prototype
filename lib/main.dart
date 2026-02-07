import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Core
import 'core/theme.dart';

// Providers
import 'providers/app_state.dart';
import 'providers/auth_provider.dart';
import 'providers/consultation_provider.dart';
import 'providers/article_provider.dart';

// Models
import 'models/medication.dart';

// Screens - Onboarding
import 'screens/onboarding/splash_screen.dart';
import 'screens/onboarding/login_screen.dart';
import 'screens/onboarding/register_screen.dart';
import 'screens/onboarding/role_selection_screen.dart';

// Screens - Patient
import 'screens/patient/camera_scan_screen.dart';
import 'screens/patient/processing_screen.dart';
import 'screens/patient/validation_screen.dart';
import 'screens/patient/scan_result_screen.dart';
import 'screens/patient/task_detail_screen.dart';
import 'screens/patient/connect_to_caregiver_screen.dart';
import 'screens/notification_list_screen.dart';

// Screens - Report
import 'screens/report/pdf_preview_screen.dart';

// Screens - Chat
import 'screens/chat/consultation_screen.dart';

// Navigation
import 'widgets/patient_navigation.dart';
import 'widgets/caregiver_navigation.dart';
import 'widgets/kiosk_wrapper.dart'; // Import KioskWrapper

import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  // Enable Wakelock to keep screen on
  await WakelockPlus.enable();

  // Enter immersive mode (hides status bar and navigation bar)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const PulangSehatApp());
}

final GlobalKey<NavigatorState> APP_NAVIGATOR_KEY = GlobalKey<NavigatorState>();

class PulangSehatApp extends StatelessWidget {
  const PulangSehatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AppState()),
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => ConsultationProvider()),
        ChangeNotifierProvider(create: (context) => ArticleProvider()),
      ],
      child: KioskWrapper( // Verify Wrapper is used
        child: MaterialApp(
          title: 'PulangSehat',
          navigatorKey: APP_NAVIGATOR_KEY,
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
              case '/register':
                return MaterialPageRoute(
                  builder: (_) => const RegisterScreen(),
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
                  settings: settings,
                );
              case '/validation':
                return MaterialPageRoute(
                  builder: (_) => const ValidationScreen(),
                  settings: settings,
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
              case '/scan-result':
                return MaterialPageRoute(
                  builder: (_) => const ScanResultScreen(),
                  settings: settings,
                );
              case '/notifications':
                return MaterialPageRoute(
                  builder: (_) => const NotificationListScreen(),
                );
              case '/consultation':
                return MaterialPageRoute(
                  builder: (_) => const ConsultationScreen(),
                );
              case '/connect-to-caregiver':
                return MaterialPageRoute(
                  builder: (_) => const ConnectToCaregiverScreen(),
                );
              default:
                return MaterialPageRoute(
                  builder: (_) => const SplashScreen(),
                );
            }
          },
        ),
      ),
    );
  }
}

