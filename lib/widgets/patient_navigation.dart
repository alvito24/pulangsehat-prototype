import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/patient/patient_home_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/report/report_screen.dart';
import '../screens/profile/profile_screen.dart';

class PatientNavigation extends StatefulWidget {
  const PatientNavigation({super.key});

  @override
  State<PatientNavigation> createState() => _PatientNavigationState();
}

class _PatientNavigationState extends State<PatientNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const PatientHomeScreen(),
    const _ScheduleScreen(),
    const ChatScreen(),
    const ReportScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              icon: Icon(Icons.chat_outlined),
              activeIcon: Icon(Icons.chat_rounded),
              label: 'Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.description_outlined),
              activeIcon: Icon(Icons.description_rounded),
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
    );
  }
}

class _ScheduleScreen extends StatelessWidget {
  const _ScheduleScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Obat'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildDaySection(context, 'Hari Ini', [
            _buildScheduleItem(context, '08:00', 'Paracetamol', '500mg', true),
            _buildScheduleItem(context, '12:00', 'Amoxicillin', '250mg', false),
            _buildScheduleItem(context, '19:00', 'Vitamin C', '1000mg', false),
          ]),
          const SizedBox(height: 24),
          _buildDaySection(context, 'Besok', [
            _buildScheduleItem(context, '08:00', 'Paracetamol', '500mg', false),
            _buildScheduleItem(context, '12:00', 'Amoxicillin', '250mg', false),
            _buildScheduleItem(context, '19:00', 'Vitamin C', '1000mg', false),
          ]),
        ],
      ),
    );
  }

  Widget _buildDaySection(BuildContext context, String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        ...items,
      ],
    );
  }

  Widget _buildScheduleItem(BuildContext context, String time, String name, String dose, bool completed) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: completed 
              ? AppColors.successLight 
              : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            time,
            style: TextStyle(
              color: completed ? AppColors.success : AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(name),
        subtitle: Text(dose),
        trailing: Icon(
          completed ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: completed ? AppColors.success : AppColors.disabled,
        ),
      ),
    );
  }
}
