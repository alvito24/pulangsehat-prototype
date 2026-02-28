import 'package:flutter/material.dart';
import '../../models/activity_task.dart';
import '../../models/activity_completion_log.dart';
import '../../services/activity_task_service.dart';
import '../../core/theme.dart';

class ActivityTaskDetailScreen extends StatefulWidget {
  final ActivityTask task;

  const ActivityTaskDetailScreen({
    super.key,
    required this.task,
  });

  @override
  State<ActivityTaskDetailScreen> createState() => _ActivityTaskDetailScreenState();
}

class _ActivityTaskDetailScreenState extends State<ActivityTaskDetailScreen> {
  final ActivityTaskService _taskService = ActivityTaskService();
  
  List<ActivityCompletionLog> _completionHistory = [];
  bool _isLoading = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadCompletionHistory();
  }

  Future<void> _loadCompletionHistory() async {
    setState(() => _isLoading = true);
    
    try {
      final history = await _taskService.getCompletionHistory(widget.task.id);
      
      if (mounted) {
        setState(() {
          _completionHistory = history;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat riwayat: $e')),
        );
      }
    }
  }

  Future<void> _deleteTask() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: const Text('Apakah Anda yakin ingin menghapus tugas ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);

    try {
      await _taskService.deleteTask(widget.task.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas berhasil dihapus')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus tugas: $e')),
        );
      }
    }
  }

  Future<void> _toggleTaskStatus() async {
    try {
      await _taskService.updateTask(
        widget.task.id,
        {'isActive': !widget.task.isActive},
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.task.isActive ? 'Tugas dinonaktifkan' : 'Tugas diaktifkan',
            ),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah status: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        actions: [
          IconButton(
            icon: Icon(widget.task.isActive ? Icons.pause : Icons.play_arrow),
            onPressed: _toggleTaskStatus,
            tooltip: widget.task.isActive ? 'Nonaktifkan' : 'Aktifkan',
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _isDeleting ? null : _deleteTask,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Task Info Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _getActivityColor(widget.task.activityType).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _getActivityIcon(widget.task.activityType),
                                  color: _getActivityColor(widget.task.activityType),
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.task.title,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _getActivityLabel(widget.task.activityType),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          
                          if (widget.task.description != null) ...[
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 8),
                            Text(
                              widget.task.description!,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                          
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 8),
                          
                          // Target
                          if (widget.task.targetValue != null)
                            _buildInfoRow(
                              Icons.flag,
                              'Target',
                              '${widget.task.targetValue} ${widget.task.targetUnit ?? ''}',
                            ),
                          
                          // Frequency
                          _buildInfoRow(
                            Icons.repeat,
                            'Frekuensi',
                            _getFrequencyLabel(widget.task.frequency),
                          ),
                          
                          // Status
                          _buildInfoRow(
                            Icons.info,
                            'Status',
                            widget.task.isActive ? 'Aktif' : 'Nonaktif',
                          ),
                          
                          // Completion count
                          _buildInfoRow(
                            Icons.check_circle,
                            'Total Selesai',
                            '${widget.task.completionCount} kali',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Completion History
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Penyelesaian',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_completionHistory.length} entri',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  if (_completionHistory.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: const Center(
                        child: Text(
                          'Belum ada riwayat penyelesaian',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ..._completionHistory.map((log) => _buildHistoryItem(log)),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(ActivityCompletionLog log) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: log.status == 'completed'
                ? Colors.green[50]
                : Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            log.status == 'completed' ? Icons.check : Icons.remove,
            color: log.status == 'completed' ? Colors.green : Colors.orange,
          ),
        ),
        title: Text(
          log.status == 'completed' ? 'Selesai' : 'Dilewati',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(_formatDate(log.completedAt)),
        trailing: log.actualValue != null
            ? Text(
                '${log.actualValue} ${widget.task.targetUnit ?? ''}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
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

  String _getFrequencyLabel(String frequency) {
    switch (frequency.toLowerCase()) {
      case 'daily':
        return 'Setiap Hari';
      case 'weekly':
        return 'Mingguan';
      case 'custom':
        return 'Kustom';
      default:
        return frequency;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Hari ini, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Kemarin, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
