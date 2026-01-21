import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/app_state.dart';
import '../../models/medication.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _showSuccess = false;

  void _handleTakeMedication(Medication medication) {
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateMedicationStatus(medication.id, MedicationStatus.completed);
    
    setState(() {
      _showSuccess = true;
    });

    // Auto pop after showing success
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final medication = ModalRoute.of(context)!.settings.arguments as Medication;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Obat'),
      ),
      body: _showSuccess
          ? _buildSuccessView(medication)
          : _buildDetailView(medication),
    );
  }

  Widget _buildSuccessView(Medication medication) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(
              color: AppColors.successLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 80,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Selesai!',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${medication.name} sudah diminum',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailView(Medication medication) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Medication Image Placeholder
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.lightSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.medication_rounded,
                  size: 80,
                  color: AppColors.primaryMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Gambar Obat',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Medication Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    medication.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.darkAccent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.scale_outlined, 'Dosis', medication.dose),
                  _buildInfoRow(Icons.repeat_rounded, 'Frekuensi', medication.frequency),
                  _buildInfoRow(Icons.access_time_rounded, 'Waktu', medication.formattedTime),
                  _buildInfoRow(Icons.info_outline, 'Instruksi', medication.instructions),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _getStatusBgColor(medication.status),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _getStatusColor(medication.status),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getStatusIcon(medication.status),
                  color: _getStatusColor(medication.status),
                ),
                const SizedBox(width: 8),
                Text(
                  'Status: ${medication.statusText}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: _getStatusColor(medication.status),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Take Medication Button
          if (medication.status == MedicationStatus.pending)
            SizedBox(
              height: 64,
              child: ElevatedButton.icon(
                onPressed: () => _handleTakeMedication(medication),
                icon: const Icon(Icons.check_rounded, size: 28),
                label: Text(
                  'Sudah Minum',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(MedicationStatus status) {
    switch (status) {
      case MedicationStatus.pending:
        return AppColors.warning;
      case MedicationStatus.completed:
        return AppColors.success;
      case MedicationStatus.missed:
        return AppColors.error;
    }
  }

  Color _getStatusBgColor(MedicationStatus status) {
    switch (status) {
      case MedicationStatus.pending:
        return AppColors.warningLight;
      case MedicationStatus.completed:
        return AppColors.successLight;
      case MedicationStatus.missed:
        return AppColors.errorLight;
    }
  }

  IconData _getStatusIcon(MedicationStatus status) {
    switch (status) {
      case MedicationStatus.pending:
        return Icons.schedule_rounded;
      case MedicationStatus.completed:
        return Icons.check_circle_rounded;
      case MedicationStatus.missed:
        return Icons.error_rounded;
    }
  }
}
