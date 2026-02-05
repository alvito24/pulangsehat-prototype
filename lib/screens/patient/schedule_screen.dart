import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/medication_service.dart';
import '../../models/dashboard_model.dart';
import '../../services/notification_service.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final MedicationService _medicationService = MedicationService();
  List<ScheduleItem> _schedule = [];
  bool _isLoading = true;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    _subscription = NotificationService().scheduleUpdates.listen((event) {
      if (mounted) {
         _loadData();
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
      if (user?.patientProfileId != null) {
        final dashboard = await _medicationService.getPatientDashboard(user!.patientProfileId!);
        if (mounted) {
          setState(() {
            _schedule = dashboard.schedule;
            _isLoading = false;
          });
        }
      } else {
         if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading schedule: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Obat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
               setState(() => _isLoading = true);
               _loadData();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _schedule.isEmpty
              ? _buildEmptyState()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildDaySection(context, 'Hari Ini', _schedule),
                  ],
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.calendar_today_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            "Belum ada jadwal obat",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySection(BuildContext context, String title, List<ScheduleItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        ...items.map((item) => _buildScheduleItem(context, item)),
      ],
    );
  }

  Widget _buildScheduleItem(BuildContext context, ScheduleItem item) {
    // Determine time display
    String timeDisplay = item.timeOfDay;
    if (item.timeWindowStart.isNotEmpty && item.timeWindowEnd.isNotEmpty) {
      timeDisplay = "${item.timeWindowStart} - ${item.timeWindowEnd}";
    }

    bool completed = item.todayStatus == 'completed';
    bool skipped = item.todayStatus == 'skipped';
    bool missed = item.todayStatus == 'missed';

    Color bgColor = AppColors.lightSurface;
    Color timeColor = AppColors.primary;
    IconData icon = Icons.circle_outlined;
    Color iconColor = AppColors.disabled;

    if (completed) {
      bgColor = AppColors.successLight;
      timeColor = AppColors.success;
      icon = Icons.check_circle_rounded;
      iconColor = AppColors.success;
    } else if (skipped) {
      bgColor = Colors.orange.shade50;
      timeColor = Colors.orange;
      icon = Icons.remove_circle_outline;
      iconColor = Colors.orange;
    } else if (missed) {
       bgColor = Colors.red.shade50;
       timeColor = Colors.red;
       icon = Icons.error_outline;
       iconColor = Colors.red;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () {
           Navigator.pushNamed(context, '/task-detail', arguments: item).then((_) {
               _loadData();
           });
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            timeDisplay,
            style: TextStyle(
              color: timeColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(item.medicationName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("${item.dosage} • ${item.timingRelation}"),
        trailing: Icon(
          icon,
          color: iconColor,
        ),
      ),
    );
  }
}
