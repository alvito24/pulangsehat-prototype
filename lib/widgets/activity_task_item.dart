import 'package:flutter/material.dart';
import '../models/activity_task.dart';
import '../core/theme.dart';

class ActivityTaskItem extends StatelessWidget {
  final ActivityTask task;
  final VoidCallback? onComplete;
  final VoidCallback? onSkip;
  final VoidCallback? onTap;

  const ActivityTaskItem({
    super.key,
    required this.task,
    this.onComplete,
    this.onSkip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = false; // TODO: Get from completion logs
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? Colors.green[50]
                      : _getActivityColor(task.activityType).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.check_circle
                      : _getActivityIcon(task.activityType),
                  color: isCompleted
                      ? Colors.green
                      : _getActivityColor(task.activityType),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted ? Colors.grey : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getActivityColor(task.activityType).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getActivityLabel(task.activityType),
                            style: TextStyle(
                              fontSize: 10,
                              color: _getActivityColor(task.activityType),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (task.targetValue != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '${task.targetValue} ${task.targetUnit ?? ''}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              
              // Action buttons
              if (!isCompleted && (onComplete != null || onSkip != null)) ...[
                const SizedBox(width: 8),
                Column(
                  children: [
                    if (onComplete != null)
                      IconButton(
                        icon: const Icon(Icons.check, size: 20),
                        color: Colors.green,
                        onPressed: onComplete,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Selesai',
                      ),
                    if (onSkip != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        color: Colors.orange,
                        onPressed: onSkip,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Lewati',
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

  IconData _getActivityIcon(String type) {
    switch (type.toLowerCase()) {
      case 'exercise':
        return Icons.fitness_center;
      case 'diet':
        return Icons.restaurant;
      case 'medication':
        return Icons.medication;
      case 'wellness':
        return Icons.spa;
      case 'reading':
        return Icons.menu_book;
      default:
        return Icons.task_alt;
    }
  }

  Color _getActivityColor(String type) {
    switch (type.toLowerCase()) {
      case 'exercise':
        return Colors.orange;
      case 'diet':
        return Colors.green;
      case 'medication':
        return Colors.blue;
      case 'wellness':
        return Colors.purple;
      case 'reading':
        return Colors.teal;
      default:
        return AppColors.primary;
    }
  }

  String _getActivityLabel(String type) {
    switch (type.toLowerCase()) {
      case 'exercise':
        return 'Olahraga';
      case 'diet':
        return 'Diet';
      case 'medication':
        return 'Obat';
      case 'wellness':
        return 'Wellness';
      case 'reading':
        return 'Membaca';
      default:
        return type;
    }
  }
}
