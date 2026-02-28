import 'package:flutter/material.dart';
import '../../models/activity_task.dart';
import '../../services/activity_task_service.dart';
import '../../widgets/activity_task_item.dart';
import '../../widgets/empty_state.dart';
import '../../core/theme.dart';
import 'create_activity_task_screen.dart';
import 'activity_task_detail_screen.dart';

class ActivityTaskListScreen extends StatefulWidget {
  const ActivityTaskListScreen({super.key});

  @override
  State<ActivityTaskListScreen> createState() => _ActivityTaskListScreenState();
}

class _ActivityTaskListScreenState extends State<ActivityTaskListScreen> {
  final ActivityTaskService _taskService = ActivityTaskService();
  
  List<ActivityTask> _tasks = [];
  bool _isLoading = true;
  String _filterType = 'all';
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);
    
    try {
      final tasks = await _taskService.getTasks();
      
      if (mounted) {
        setState(() {
          _tasks = _filterTasks(tasks);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat tugas: $e')),
        );
      }
    }
  }

  List<ActivityTask> _filterTasks(List<ActivityTask> tasks) {
    return tasks.where((task) {
      // Filter by type
      if (_filterType != 'all' && task.activityType.toLowerCase() != _filterType) {
        return false;
      }
      
      // Filter by status
      if (_filterStatus == 'active' && !task.isActive) {
        return false;
      } else if (_filterStatus == 'completed' && !(task.completedToday ?? false)) {
        return false;
      } else if (_filterStatus == 'pending' && (task.completedToday ?? false)) {
        return false;
      }
      
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas Aktivitas'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                if (value.startsWith('type_')) {
                  _filterType = value.replaceFirst('type_', '');
                } else if (value.startsWith('status_')) {
                  _filterStatus = value.replaceFirst('status_', '');
                }
              });
              _loadTasks();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'type_all',
                child: Text('Semua Jenis'),
              ),
              const PopupMenuItem(
                value: 'type_exercise',
                child: Text('Olahraga'),
              ),
              const PopupMenuItem(
                value: 'type_diet',
                child: Text('Diet'),
              ),
              const PopupMenuItem(
                value: 'type_reading',
                child: Text('Membaca'),
              ),
              const PopupMenuItem(
                value: 'type_wellness',
                child: Text('Wellness'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'status_all',
                child: Text('Semua Status'),
              ),
              const PopupMenuItem(
                value: 'status_active',
                child: Text('Aktif'),
              ),
              const PopupMenuItem(
                value: 'status_completed',
                child: Text('Selesai Hari Ini'),
              ),
              const PopupMenuItem(
                value: 'status_pending',
                child: Text('Belum Selesai'),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: _tasks.isEmpty
                  ? EmptyState(
                      icon: Icons.task_alt,
                      title: 'Belum Ada Tugas',
                      description: 'Buat tugas aktivitas untuk memulai',
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Filter chips
                        if (_filterType != 'all' || _filterStatus != 'all') ...[
                          Wrap(
                            spacing: 8,
                            children: [
                              if (_filterType != 'all')
                                Chip(
                                  label: Text(_getTypeLabel(_filterType)),
                                  onDeleted: () {
                                    setState(() => _filterType = 'all');
                                    _loadTasks();
                                  },
                                ),
                              if (_filterStatus != 'all')
                                Chip(
                                  label: Text(_getStatusLabel(_filterStatus)),
                                  onDeleted: () {
                                    setState(() => _filterStatus = 'all');
                                    _loadTasks();
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                        
                        // Task list
                        ..._tasks.map((task) => ActivityTaskItem(
                          task: task,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ActivityTaskDetailScreen(task: task),
                              ),
                            );
                            if (result == true) {
                              _loadTasks();
                            }
                          },
                          onComplete: () async {
                            try {
                              await _taskService.completeTask(task.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Tugas selesai!')),
                                );
                                _loadTasks();
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Gagal menyelesaikan: $e')),
                                );
                              }
                            }
                          },
                          onSkip: () async {
                            try {
                              await _taskService.skipTask(task.id);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Tugas dilewati')),
                                );
                                _loadTasks();
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Gagal melewati: $e')),
                                );
                              }
                            }
                          },
                        )),
                      ],
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CreateActivityTaskScreen(),
            ),
          );
          if (result == true) {
            _loadTasks();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Buat Tugas'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'exercise':
        return 'Olahraga';
      case 'diet':
        return 'Diet';
      case 'reading':
        return 'Membaca';
      case 'wellness':
        return 'Wellness';
      default:
        return type;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'active':
        return 'Aktif';
      case 'completed':
        return 'Selesai';
      case 'pending':
        return 'Belum Selesai';
      default:
        return status;
    }
  }
}
