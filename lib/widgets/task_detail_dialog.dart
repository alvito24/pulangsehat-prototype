import 'package:flutter/material.dart';
import '../models/activity_task.dart';
import '../core/theme.dart';

class TaskDetailDialog extends StatelessWidget {
  final ActivityTask task;
  final VoidCallback? onComplete;
  final VoidCallback? onSkip;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TaskDetailDialog({
    super.key,
    required this.task,
    this.onComplete,
    this.onSkip,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon and close button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getActivityColor(task.activityType).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getActivityIcon(task.activityType),
                      color: _getActivityColor(task.activityType),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Detail Tugas',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getActivityLabel(task.activityType),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _getActivityColor(task.activityType),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              
              // Task Title
              const Text(
                'Judul Tugas',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                task.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              // Description (if available)
              if (task.description != null && task.description!.isNotEmpty) ...[
                const Text(
                  'Deskripsi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  task.description!,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
              ],
              
              // Frequency
              _buildInfoRow(
                icon: Icons.repeat,
                label: 'Frekuensi',
                value: _getFrequencyLabel(task.frequency),
              ),
              const SizedBox(height: 12),
              
              // Target (if available)
              if (task.targetValue != null) ...[
                _buildInfoRow(
                  icon: Icons.flag,
                  label: 'Target',
                  value: '${task.targetValue} ${task.targetUnit ?? ''}',
                ),
                const SizedBox(height: 12),
              ],
              
              // Scheduled Days (if available)
              if (task.scheduledDays.isNotEmpty) ...[
                _buildInfoRow(
                  icon: Icons.calendar_today,
                  label: 'Hari',
                  value: task.scheduledDays.join(', '),
                ),
                const SizedBox(height: 12),
              ],
              
              // Time of Day (if available)
              if (task.scheduledTime != null) ...[
                _buildInfoRow(
                  icon: Icons.access_time,
                  label: 'Waktu',
                  value: task.scheduledTime!,
                ),
                const SizedBox(height: 12),
              ],
              
              // Status
              _buildInfoRow(
                icon: task.isActive ? Icons.check_circle : Icons.cancel,
                label: 'Status',
                value: task.isActive ? 'Aktif' : 'Tidak Aktif',
                valueColor: task.isActive ? Colors.green : Colors.red,
              ),
              
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 12),
              
              // Action Buttons
              Row(
                children: [
                  if (onComplete != null)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          onComplete!();
                        },
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Selesai'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  if (onComplete != null && onSkip != null)
                    const SizedBox(width: 8),
                  if (onSkip != null)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          onSkip!();
                        },
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Lewati'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                ],
              ),
              
              // Edit and Delete buttons
              if (onEdit != null || onDelete != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (onEdit != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            onEdit!();
                          },
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Edit'),
                        ),
                      ),
                    if (onEdit != null && onDelete != null)
                      const SizedBox(width: 8),
                    if (onDelete != null)
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            onDelete!();
                          },
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Hapus'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  IconData _getActivityIcon(String type) {
    switch (type.toUpperCase()) {
      case 'EXERCISE':
        return Icons.fitness_center;
      case 'DIET':
        return Icons.restaurant;
      case 'MEDICATION':
        return Icons.medication;
      case 'WELLNESS':
        return Icons.spa;
      case 'CUSTOM':
        return Icons.task_alt;
      default:
        return Icons.task_alt;
    }
  }

  Color _getActivityColor(String type) {
    switch (type.toUpperCase()) {
      case 'EXERCISE':
        return Colors.orange;
      case 'DIET':
        return Colors.green;
      case 'MEDICATION':
        return Colors.blue;
      case 'WELLNESS':
        return Colors.purple;
      case 'CUSTOM':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  String _getActivityLabel(String type) {
    switch (type.toUpperCase()) {
      case 'EXERCISE':
        return 'Olahraga';
      case 'DIET':
        return 'Diet';
      case 'MEDICATION':
        return 'Obat';
      case 'WELLNESS':
        return 'Wellness';
      case 'CUSTOM':
        return 'Lainnya';
      default:
        return type;
    }
  }

  String _getFrequencyLabel(String frequency) {
    switch (frequency.toUpperCase()) {
      case 'DAILY':
        return 'Harian';
      case 'WEEKLY':
        return 'Mingguan';
      case 'CUSTOM':
        return 'Kustom';
      default:
        return frequency;
    }
  }
}
