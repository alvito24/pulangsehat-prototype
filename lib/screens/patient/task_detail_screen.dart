import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/medication_service.dart';
import '../../models/dashboard_model.dart';
import '../../models/medication_model.dart'; // For ScheduleLogModel
import '../../core/config/env_config.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final MedicationService _medicationService = MedicationService();
  bool _isLoading = false;
  bool _showSuccess = false;
  ScheduleItem? _scheduleItem;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduleItem == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ScheduleItem) {
        _scheduleItem = args;
      }
    }
  }

  Future<void> _handleStatusUpdate(String status) async {
    if (_scheduleItem == null) return;

    setState(() => _isLoading = true);

    try {
      await _medicationService.logScheduleStatus(_scheduleItem!.id, {
        'status': status,
        'scheduledDate': DateTime.now()
            .toIso8601String(), // Explicitly send today
      });

      if (mounted) {
        setState(() {
          _isLoading = false;
          _showSuccess = true;
        });

        // Delay pop
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted)
            Navigator.pop(context, true); // Return true to trigger reload
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Gagal mengupdate status: $e")));
      }
    }
  }

  Future<void> _showHistory() async {
    if (_scheduleItem == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => _HistorySheet(
          scheduleId: _scheduleItem!.id,
          scrollController: scrollController,
        ),
      ),
    );
  }

  Future<void> _setReminder() async {
    if (_scheduleItem == null) return;

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() => _isLoading = true);
      try {
        final timeStr =
            "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
        await _medicationService.setScheduleReminder(
          _scheduleItem!.id,
          timeStr,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pengingat berhasil diatur')),
          );
          setState(() => _isLoading = false);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal mengatur pengingat: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_scheduleItem == null)
      return const Scaffold(body: Center(child: Text("Invalid Arguments")));

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Jadwal Obat')),
      body: _showSuccess ? _buildSuccessView() : _buildDetailView(),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              size: 80,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "Status Berhasil Diupdate!",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Image
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _scheduleItem!.imageUrl.isNotEmpty
                  ? Image.network(
                      "${EnvConfig.baseUrl}${_scheduleItem!.imageUrl}",
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 200,
                        width: double.infinity,
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.medication,
                          size: 64,
                          color: Colors.grey,
                        ),
                      ),
                    )
                  : Container(
                      height: 200,
                      width: double.infinity,
                      color: Colors.grey[200],
                      child: const Icon(
                        Icons.medication,
                        size: 64,
                        color: Colors.grey,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),

          Text(
            _scheduleItem!.medicationName,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Chip(
            label: Text(_scheduleItem!.todayStatus.toUpperCase()),
            backgroundColor: _getStatusColor(
              _scheduleItem!.todayStatus,
            ).withValues(alpha: 0.1),
            labelStyle: TextStyle(
              color: _getStatusColor(_scheduleItem!.todayStatus),
            ),
          ),

          const SizedBox(height: 32),

          _buildInfoRow(
            Icons.access_time,
            "Waktu",
            (_scheduleItem!.timeWindowStart.isNotEmpty &&
                    _scheduleItem!.timeWindowEnd.isNotEmpty)
                ? "${_scheduleItem!.timeWindowStart} - ${_scheduleItem!.timeWindowEnd}"
                : _scheduleItem!.timeOfDay,
          ),
          _buildInfoRow(Icons.medical_services, "Dosis", _scheduleItem!.dosage),
          _buildInfoRow(
            Icons.restaurant,
            "Aturan",
            _scheduleItem!.timingRelation,
          ),
          if (_scheduleItem!.instructions != null &&
              _scheduleItem!.instructions!.isNotEmpty)
            _buildInfoRow(
              Icons.info_outline,
              "Instruksi",
              _scheduleItem!.instructions!,
            ),

          const SizedBox(height: 40),

          if (_scheduleItem!.todayStatus == 'pending') ...[
            ElevatedButton.icon(
              onPressed: _isLoading
                  ? null
                  : () => _handleStatusUpdate('completed'),
              icon: const Icon(Icons.check),
              label: const Text('Sudah Diminum'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ] else
            const Center(
              child: Text(
                "Status jadwal ini sudah final untuk hari ini.",
                style: TextStyle(color: Colors.grey),
              ),
            ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: _showHistory,
                icon: const Icon(Icons.history),
                label: const Text('Riwayat'),
              ),
              TextButton.icon(
                onPressed: _setReminder,
                icon: const Icon(Icons.alarm),
                label: const Text('Ingatkan Saya'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey, size: 20),
          const SizedBox(width: 12),
          Text("$label: ", style: const TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'completed') return Colors.green;
    if (status == 'skipped') return Colors.orange;
    if (status == 'missed') return Colors.red;
    return Colors.grey;
  }
}

class _HistorySheet extends StatelessWidget {
  final String scheduleId;
  final ScrollController scrollController;

  const _HistorySheet({
    required this.scheduleId,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final MedicationService service = MedicationService();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Text(
            "Riwayat Konsumsi",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<List<ScheduleLogModel>>(
              future: service.getScheduleHistory(scheduleId),
              builder: (ctx, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                final logs = snapshot.data ?? [];
                if (logs.isEmpty) {
                  return const Center(child: Text("Belum ada riwayat."));
                }
                return ListView.builder(
                  controller: scrollController,
                  itemCount: logs.length,
                  itemBuilder: (ctx, i) {
                    final log = logs[i];
                    return ListTile(
                      leading: Icon(
                        log.status == 'completed'
                            ? Icons.check_circle
                            : Icons.remove_circle,
                        color: log.status == 'completed'
                            ? Colors.green
                            : Colors.orange,
                      ),
                      title: Text(
                        log.scheduledDate.toLocal().toString().split(' ')[0],
                      ),
                      subtitle: Text(
                        log.completedAt != null
                            ? "Diminum jam ${log.completedAt!.hour}:${log.completedAt!.minute.toString().padLeft(2, '0')}"
                            : "Tidak diminum",
                      ),
                      trailing: Text(
                        log.status.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
