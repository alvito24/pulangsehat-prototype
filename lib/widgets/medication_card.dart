import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/medication.dart';

class MedicationCard extends StatelessWidget {
  final Medication medication;
  final VoidCallback onTap;

  const MedicationCard({
    super.key,
    required this.medication,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: AppColors.primaryLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Time Badge
              Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _getStatusBgColor(),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      medication.formattedTime,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: _getStatusColor(),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              
              // Medication Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medication.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.darkAccent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${medication.dose} • ${medication.frequency}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Status Icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _getStatusBgColor(),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getStatusIcon(),
                  color: _getStatusColor(),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor() {
    switch (medication.status) {
      case MedicationStatus.pending:
        return AppColors.warning;
      case MedicationStatus.completed:
        return AppColors.success;
      case MedicationStatus.missed:
        return AppColors.error;
    }
  }

  Color _getStatusBgColor() {
    switch (medication.status) {
      case MedicationStatus.pending:
        return AppColors.warningLight;
      case MedicationStatus.completed:
        return AppColors.successLight;
      case MedicationStatus.missed:
        return AppColors.errorLight;
    }
  }

  IconData _getStatusIcon() {
    switch (medication.status) {
      case MedicationStatus.pending:
        return Icons.schedule_rounded;
      case MedicationStatus.completed:
        return Icons.check_circle_rounded;
      case MedicationStatus.missed:
        return Icons.error_rounded;
    }
  }
}
