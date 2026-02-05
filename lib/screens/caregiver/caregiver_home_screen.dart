import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/user_service.dart';
import '../../services/medication_service.dart';
import '../../core/config/env_config.dart';
import '../../models/dashboard_model.dart'; // Import models
import 'medication_detail_screen.dart';

class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({super.key});

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  final MedicationService _medicationService = MedicationService();
  final UserService _userService = UserService();
  
  bool _isLoading = true;
  List<ScheduleItem> _upcomingSchedules = [];
  List<PatientData> _patients = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    print("Fetching caregiver dashboard...");
    try {
      final dashboard = await _medicationService.getCaregiverDashboard();
      
      if (mounted) {
        print("Dashboard Data: Upcoming=${dashboard.upcomingSchedules.length}, Patients=${dashboard.patients.length}");

        setState(() {
          _upcomingSchedules = dashboard.upcomingSchedules;
          _patients = dashboard.patients;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading home data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Caregiver'),
        automaticallyImplyLeading: false,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: () async {
               await _loadData();
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Section 1: Upcoming Schedules (Horizontal)
                  Text(
                    'Jadwal Terdekat',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 140,
                    child: _upcomingSchedules.isEmpty
                      ? _buildEmptyState('Tidak ada jadwal terdekat')
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _upcomingSchedules.length,
                          itemBuilder: (context, index) {
                            return _buildUpcomingCard(_upcomingSchedules[index]);
                          },
                        ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Section 2: Patient Breakdown (Vertical)
                  Text(
                    'Daftar Pasien',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  if (_patients.isEmpty)
                    _buildEmptyState('Belum ada pasien')
                  else
                    ..._patients.map((patient) => _buildPatientExpansionTile(patient)),
  
                  const SizedBox(height: 80), // Bottom padding
                ],
              ),
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
             // Navigate to scan but we need to select patient first.
             // For now, simpler to navigate to selection screen if multiple patients
             Navigator.pushNamed(context, '/camera-scan');
        },
        label: const Text('Scan Obat Baru'),
        icon: const Icon(Icons.camera_alt),
      ),
    );
  }

  Widget _buildUpcomingCard(ScheduleItem schedule) {
    // Determine time display
    String timeDisplay = schedule.timeOfDay;
    if (schedule.timeWindowStart.isNotEmpty && schedule.timeWindowEnd.isNotEmpty) {
      timeDisplay = "${schedule.timeWindowStart} - ${schedule.timeWindowEnd}";
    }

    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: AppColors.primary,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Container(
                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                     decoration: BoxDecoration(
                       color: Colors.white.withOpacity(0.2),
                       borderRadius: BorderRadius.circular(8)
                     ),
                     child: Text(
                       timeDisplay, 
                       style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13) // Smaller font to fit
                    ),
                   ),
                   Icon(Icons.notifications_active, color: Colors.white.withOpacity(0.8), size: 18),
                ],
              ),
              const Spacer(),
              Text(
                schedule.medicationName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Pasien: ${schedule.patientName ?? "Unknown"}',
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Dos: ${schedule.dosage}',
                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientExpansionTile(PatientData data) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.lightSurface,
          child: const Icon(Icons.person, color: AppColors.primary),
        ),
        title: Text(data.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${data.schedules.length} Jadwal • ${data.medications.length} Obat'),
        children: [
           ...data.schedules.map((schedule) {
             String timeDisplay = schedule.timeOfDay;
             if (schedule.timeWindowStart.isNotEmpty && schedule.timeWindowEnd.isNotEmpty) {
               timeDisplay = "${schedule.timeWindowStart} - ${schedule.timeWindowEnd}";
             }

             return ListTile(
               contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
               dense: true,
               leading: const Icon(Icons.access_time, size: 16, color: Colors.grey),
               title: Text('$timeDisplay - ${schedule.medicationName}'),
               subtitle: Text('${schedule.dosage} • ${schedule.timingRelation}'),
               trailing: const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
             );
           }),
           if (data.medications.isNotEmpty) ...[
             const Divider(),
             const Padding(
               padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
               child: Align(
                 alignment: Alignment.centerLeft,
                 child: Text('Daftar Obat (Ketuk untuk Edit)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
               ),
             ),
             ...data.medications.map((med) {
               return ListTile(
                 dense: true,
                 leading: const Icon(Icons.medication, size: 16, color: AppColors.primary),
                 title: Text(med.name),
                 subtitle: Text(med.dosage),
                 trailing: const Icon(Icons.edit_note, size: 16, color: Colors.blueGrey),
                 onTap: () async {
                   final result = await Navigator.push(
                     context,
                     MaterialPageRoute(builder: (_) => MedicationDetailScreen(medication: med)),
                   );
                   if (result == true) {
                     setState(() => _isLoading = true);
                     _loadData();
                   }
                 },
               );
             }),
           ],
           Padding(
             padding: const EdgeInsets.all(8.0),
             child: TextButton.icon(
               onPressed: () => _showPairingCode(context, data.id),
               icon: const Icon(Icons.link),
               label: const Text('Lihat Kode Pairing'),
             ),
           )
        ],
      ),
    );
  }


  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined, size: 32, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPairingCode(BuildContext context, String patientProfileId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await _medicationService.generatePairingCode(patientProfileId);
      Navigator.pop(context); // Pop loader

      final code = result.pairingCode;
      // final expiresAt = result.expiresAt;

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kode Pairing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Berikan kode ini kepada pasien untuk menghubungkan aplikasi:'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Kode berlaku selama 15 menit',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Pop loader
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat kode: $e')),
      );
    }
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
