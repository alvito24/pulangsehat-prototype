import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/medication_provider.dart';
import '../../models/dashboard_model.dart';

/// Example implementation of Caregiver Dashboard Screen
/// Shows all connected patients and their medication status
class CaregiverDashboardExample extends StatefulWidget {
  const CaregiverDashboardExample({Key? key}) : super(key: key);

  @override
  State<CaregiverDashboardExample> createState() => _CaregiverDashboardExampleState();
}

class _CaregiverDashboardExampleState extends State<CaregiverDashboardExample> {
  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _setupRealtimeListeners();
  }

  Future<void> _loadDashboard() async {
    final provider = context.read<MedicationProvider>();
    await provider.initializeSocket();
    await provider.loadCaregiverDashboard();
  }

  void _setupRealtimeListeners() {
    final provider = context.read<MedicationProvider>();
    
    // Listen for real-time updates
    // Provider already handles this internally
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor Pasien'),
        actions: [
          // Socket connection indicator
          Consumer<MedicationProvider>(
            builder: (context, provider, child) {
              return IconButton(
                icon: Icon(
                  provider.isSocketConnected 
                      ? Icons.wifi 
                      : Icons.wifi_off,
                  color: provider.isSocketConnected 
                      ? Colors.green 
                      : Colors.red,
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        provider.isSocketConnected
                            ? 'Terhubung real-time'
                            : 'Tidak terhubung',
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: Consumer<MedicationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadDashboard,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final dashboard = provider.caregiverDashboard;
          if (dashboard == null) {
            return const Center(child: Text('Tidak ada data'));
          }

          return RefreshIndicator(
            onRefresh: _loadDashboard,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Summary Card
                _buildSummaryCard(dashboard),
                
                const SizedBox(height: 24),
                
                // Upcoming Schedules
                if (dashboard.upcomingSchedules.isNotEmpty) ...[
                  const Text(
                    'Jadwal Mendatang',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...dashboard.upcomingSchedules.take(3).map((schedule) {
                    return _buildUpcomingScheduleCard(schedule);
                  }),
                  const SizedBox(height: 24),
                ],
                
                // Patients List
                const Text(
                  'Daftar Pasien',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                
                if (dashboard.patients.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('Belum ada pasien terhubung'),
                      ),
                    ),
                  )
                else
                  ...dashboard.patients.map((patient) {
                    return _buildPatientCard(patient);
                  }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Navigate to add patient screen
          // Show pairing code dialog
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Pasien'),
      ),
    );
  }

  Widget _buildSummaryCard(CaregiverDashboardModel dashboard) {
    int totalSchedules = 0;
    int completedCount = 0;
    int missedCount = 0;
    
    for (var patient in dashboard.patients) {
      totalSchedules += patient.schedules.length;
      completedCount += patient.schedules
          .where((s) => s.todayStatus == 'completed')
          .length;
      missedCount += patient.schedules
          .where((s) => s.todayStatus == 'missed')
          .length;
    }

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Ringkasan Hari Ini',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  'Total',
                  totalSchedules.toString(),
                  Colors.blue,
                  Icons.medication,
                ),
                _buildSummaryItem(
                  'Selesai',
                  completedCount.toString(),
                  Colors.green,
                  Icons.check_circle,
                ),
                _buildSummaryItem(
                  'Terlewat',
                  missedCount.toString(),
                  Colors.red,
                  Icons.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingScheduleCard(ScheduleItem schedule) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.shade100,
          child: Icon(Icons.alarm, color: Colors.orange.shade700),
        ),
        title: Text(schedule.medicationName),
        subtitle: Text('${schedule.patientName} • ${schedule.timeOfDay}'),
        trailing: Text(
          schedule.timeOfDay,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildPatientCard(PatientData patient) {
    final completedCount = patient.schedules
        .where((s) => s.todayStatus == 'completed')
        .length;
    final totalCount = patient.schedules.length;
    final adherenceRate = totalCount > 0 
        ? (completedCount / totalCount * 100).toStringAsFixed(0)
        : '0';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: Text(
            patient.name[0].toUpperCase(),
            style: TextStyle(
              color: Colors.blue.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          patient.name,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '$completedCount/$totalCount obat diminum • $adherenceRate% kepatuhan',
        ),
        children: [
          const Divider(),
          if (patient.schedules.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tidak ada jadwal hari ini'),
            )
          else
            ...patient.schedules.map((schedule) {
              return _buildScheduleListItem(schedule);
            }),
        ],
      ),
    );
  }

  Widget _buildScheduleListItem(ScheduleItem schedule) {
    final statusColor = _getStatusColor(schedule.todayStatus);
    
    return Container(
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        border: Border(
          left: BorderSide(color: statusColor, width: 4),
        ),
      ),
      child: ListTile(
        title: Text(schedule.medicationName),
        subtitle: Text('${schedule.dosage} • ${schedule.timeOfDay}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _getStatusText(schedule.todayStatus),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'missed':
        return Colors.red;
      case 'skipped':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'Sudah';
      case 'pending':
        return 'Belum';
      case 'missed':
        return 'Terlewat';
      case 'skipped':
        return 'Dilewati';
      default:
        return status;
    }
  }
}
