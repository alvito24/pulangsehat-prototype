import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/medication_provider.dart';
import '../../models/dashboard_model.dart';

/// Example implementation of Patient Dashboard Screen
/// Shows next dose and today's medication schedule
class PatientDashboardExample extends StatefulWidget {
  final String patientProfileId;

  const PatientDashboardExample({
    Key? key,
    required this.patientProfileId,
  }) : super(key: key);

  @override
  State<PatientDashboardExample> createState() => _PatientDashboardExampleState();
}

class _PatientDashboardExampleState extends State<PatientDashboardExample> {
  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final provider = context.read<MedicationProvider>();
    await provider.initializeSocket();
    await provider.loadPatientDashboard(widget.patientProfileId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Obat Saya'),
        actions: [
          // Sync indicator
          Consumer<MedicationProvider>(
            builder: (context, provider, child) {
              if (provider.hasPendingLogs) {
                return IconButton(
                  icon: Badge(
                    label: Text('${provider.pendingLogsCount}'),
                    child: const Icon(Icons.sync),
                  ),
                  onPressed: () => provider.syncPendingLogs(),
                  tooltip: 'Sinkronkan data',
                );
              }
              return const SizedBox.shrink();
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

          final dashboard = provider.patientDashboard;
          if (dashboard == null) {
            return const Center(child: Text('Tidak ada data'));
          }

          return RefreshIndicator(
            onRefresh: _loadDashboard,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Next Dose Card (Large, prominent)
                if (dashboard.nextDose != null)
                  _buildNextDoseCard(dashboard.nextDose!, provider),
                
                const SizedBox(height: 24),
                
                // Today's Schedule
                const Text(
                  'Jadwal Hari Ini',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                
                if (dashboard.schedule.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('Tidak ada jadwal hari ini'),
                      ),
                    ),
                  )
                else
                  ...dashboard.schedule.map((schedule) {
                    return _buildScheduleCard(schedule, provider);
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildNextDoseCard(ScheduleItem nextDose, MedicationProvider provider) {
    return Card(
      elevation: 4,
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.alarm, size: 32, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                const Text(
                  'Obat Selanjutnya',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Medication name (Large)
            Text(
              nextDose.medicationName,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            
            // Dosage
            Text(
              nextDose.dosage,
              style: TextStyle(
                fontSize: 20,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 16),
            
            // Time
            Row(
              children: [
                Icon(Icons.access_time, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Text(
                  'Jam ${nextDose.timeOfDay}',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 16),
                if (nextDose.timingRelation.isNotEmpty)
                  Chip(
                    label: Text(_getTimingText(nextDose.timingRelation)),
                    backgroundColor: Colors.orange.shade100,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Action buttons (Large for elderly)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _markAsCompleted(nextDose.id, provider),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      minimumSize: const Size(double.infinity, 70),
                      textStyle: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('SUDAH MINUM'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _markAsSkipped(nextDose.id, provider),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 70),
                      textStyle: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('LEWATI'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleCard(ScheduleItem schedule, MedicationProvider provider) {
    final statusColor = _getStatusColor(schedule.todayStatus);
    final statusIcon = _getStatusIcon(schedule.todayStatus);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(statusIcon, size: 32, color: statusColor),
        ),
        title: Text(
          schedule.medicationName,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              schedule.dosage,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text('Jam ${schedule.timeOfDay}'),
              ],
            ),
          ],
        ),
        trailing: schedule.todayStatus == 'pending'
            ? PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'completed') {
                    _markAsCompleted(schedule.id, provider);
                  } else if (value == 'skipped') {
                    _markAsSkipped(schedule.id, provider);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'completed',
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Sudah Minum'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'skipped',
                    child: Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.orange),
                        SizedBox(width: 8),
                        Text('Lewati'),
                      ],
                    ),
                  ),
                ],
              )
            : Chip(
                label: Text(
                  _getStatusText(schedule.todayStatus),
                  style: const TextStyle(color: Colors.white),
                ),
                backgroundColor: statusColor,
              ),
      ),
    );
  }

  Future<void> _markAsCompleted(String scheduleId, MedicationProvider provider) async {
    await provider.markAsCompleted(scheduleId);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Obat berhasil dicatat'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _markAsSkipped(String scheduleId, MedicationProvider provider) async {
    await provider.markAsSkipped(scheduleId);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Obat dilewati'),
          backgroundColor: Colors.orange,
        ),
      );
    }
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

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle;
      case 'pending':
        return Icons.schedule;
      case 'missed':
        return Icons.error;
      case 'skipped':
        return Icons.cancel;
      default:
        return Icons.help;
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

  String _getTimingText(String timing) {
    switch (timing) {
      case 'before_meal':
        return 'Sebelum makan';
      case 'after_meal':
        return 'Sesudah makan';
      case 'with_meal':
        return 'Saat makan';
      case 'empty_stomach':
        return 'Perut kosong';
      default:
        return timing;
    }
  }
}
