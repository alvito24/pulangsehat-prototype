import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'providers/medication_provider.dart';
import 'utils/medication_alarm_helper.dart';
import 'screens/examples/patient_dashboard_example.dart';
import 'screens/examples/caregiver_dashboard_example.dart';

/// Example main.dart with integration setup
/// Copy this to your main.dart and customize as needed
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: '.env');
  
  // Initialize timezone for notifications
  tz.initializeTimeZones();
  
  // Initialize notification alarms
  await MedicationAlarmHelper.initialize();
  await MedicationAlarmHelper.requestPermissions();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Medication Provider for state management
        ChangeNotifierProvider(
          create: (_) => MedicationProvider(),
        ),
        // Add other providers here as needed
      ],
      child: MaterialApp(
        title: 'PulangSehat',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          // Customize theme for elderly-friendly design
          textTheme: const TextTheme(
            displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            bodyLarge: TextStyle(fontSize: 18),
            bodyMedium: TextStyle(fontSize: 16),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 60),
              textStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        home: const HomeScreen(),
        routes: {
          '/patient-dashboard': (context) => const PatientDashboardExample(
                patientProfileId: 'demo-patient-id',
              ),
          '/caregiver-dashboard': (context) => const CaregiverDashboardExample(),
        },
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PulangSehat Integration Demo'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Integration Examples',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              
              // Patient Dashboard Button
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/patient-dashboard');
                },
                icon: const Icon(Icons.person, size: 32),
                label: const Text('Patient Dashboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 80),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Caregiver Dashboard Button
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/caregiver-dashboard');
                },
                icon: const Icon(Icons.family_restroom, size: 32),
                label: const Text('Caregiver Dashboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 80),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Connection Status
              Consumer<MedicationProvider>(
                builder: (context, provider, child) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                provider.isSocketConnected
                                    ? Icons.wifi
                                    : Icons.wifi_off,
                                color: provider.isSocketConnected
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                provider.isSocketConnected
                                    ? 'Connected'
                                    : 'Disconnected',
                                style: TextStyle(
                                  color: provider.isSocketConnected
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          if (provider.hasPendingLogs) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Pending logs: ${provider.pendingLogsCount}',
                              style: const TextStyle(color: Colors.orange),
                            ),
                            TextButton(
                              onPressed: () => provider.syncPendingLogs(),
                              child: const Text('Sync Now'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              
              const SizedBox(height: 20),
              
              // Test Notification Button
              OutlinedButton.icon(
                onPressed: () async {
                  await MedicationAlarmHelper.showTestNotification();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Test notification sent!'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.notifications),
                label: const Text('Test Notification'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
