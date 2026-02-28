import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/patient/patient_home_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/patient/schedule_screen.dart';
import '../screens/report/patient_report_screen.dart';

/// Patient bottom navigation — MVP version.
///
/// MVP scope (per PRD):
///   - Beranda: Dashboard + Scan-to-Plan
///   - Jadwal: Medication schedule
///   - Laporan: Smart Medical Report
///   - Profil: User profile
///
/// Hidden for MVP (V2):
///   - Artikel (HealthLibraryScreen)
///   - Chat AI (ConsultationScreen)
class PatientNavigation extends StatefulWidget {
  const PatientNavigation({super.key});

  @override
  State<PatientNavigation> createState() => _PatientNavigationState();
}

class _PatientNavigationState extends State<PatientNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const PatientHomeScreen(),
    const ScheduleScreen(),
    const PatientReportScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent back button from going to login/register
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowMedium,
              blurRadius: 10,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_today_rounded),
              label: 'Jadwal',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.assessment_outlined),
              activeIcon: Icon(Icons.assessment_rounded),
              label: 'Laporan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    ),
    );
  }
}
