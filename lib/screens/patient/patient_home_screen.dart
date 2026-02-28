import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../widgets/medication_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/activity_task_item.dart';
import '../../widgets/create_task_dialog.dart';
import '../../widgets/task_detail_dialog.dart';
import '../../services/medication_service.dart';
import '../../services/activity_task_service.dart';
import '../../core/config/env_config.dart';
import '../../providers/auth_provider.dart';
import '../../models/dashboard_model.dart';
import '../../models/activity_task.dart';
import '../../services/notification_service.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  final MedicationService _medicationService = MedicationService();
  final ActivityTaskService _activityTaskService = ActivityTaskService();
  
  ScheduleItem? _nextDose;
  List<ScheduleItem> _schedule = [];
  List<ActivityTask> _todayTasks = [];
  bool _isLoading = true;

  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    NotificationService().init();
    _subscription = NotificationService().scheduleUpdates.listen((event) {
      if (mounted) {
        // Refresh data when schedule is updated (e.g. skipped)
        // print("UI received schedule update, reloading...");
        _loadData(); 
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
      
      if (user?.patientProfileId != null) {
        // Load medication dashboard
        final dashboard = await _medicationService.getPatientDashboard(user!.patientProfileId!);
        
        // Load today's activity tasks
        List<ActivityTask> tasks = [];
        try {
          tasks = await _activityTaskService.getTodayTasks();
        } catch (e) {
          debugPrint("Error loading activity tasks: $e");
        }
        
        if (mounted) {
          setState(() {
            _nextDose = dashboard.nextDose;
            _schedule = dashboard.schedule;
            _todayTasks = tasks;
            _isLoading = false;
            
            // Schedule local notifications for background support
            NotificationService().scheduleReminders(_schedule);
          });
        }
      } else {
         if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading patient dashboard: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showPairingDialog() async {
    // Navigate to the new connect to caregiver screen instead of showing old dialog
    final result = await Navigator.pushNamed(context, '/connect-to-caregiver');
    
    // Reload data if connection was successful
    if (result == true) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PulangSehat'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.link),
            tooltip: 'Hubungkan Caregiver',
            onPressed: _showPairingDialog,
          ),
          ValueListenableBuilder<int>(
            valueListenable: NotificationService().unreadCount,
            builder: (context, count, child) {
              return Badge(
                isLabelVisible: count > 0,
                label: Text(count > 99 ? '99+' : count.toString()),
                child: child,
              );
            },
            child: IconButton(
              icon: const Icon(Icons.notifications),
              onPressed: () {
                Navigator.pushNamed(context, '/notifications');
              },
            ),
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: () async {
               await _loadData();
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(), // Ensure scroll even if content is short
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   // Greeting
                   _buildGreetingCard(),
                   const SizedBox(height: 24),
  
                   // Next Dose Hero Card
                   Text("Obat Berikutnya", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 12),
                   _nextDose != null ? _buildNextDoseCard(_nextDose!) : _buildEmptyState("Tidak ada jadwal obat berikutnya"),
  
                   const SizedBox(height: 24),
                   
                   const SizedBox(height: 24),
                   
                   // Activity Tasks Section
                   if (_todayTasks.isNotEmpty) ...[
                     Text(
                       "Tugas Hari Ini",
                       style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                     ),
                     const SizedBox(height: 12),
                     ..._todayTasks.map((task) => ActivityTaskItem(
                       task: task,
                       onTap: () {
                         showDialog(
                           context: context,
                           builder: (_) => TaskDetailDialog(
                             task: task,
                             onComplete: () async {
                               try {
                                 await _activityTaskService.completeTask(task.id);
                                 if (mounted) {
                                   ScaffoldMessenger.of(context).showSnackBar(
                                     const SnackBar(content: Text('Tugas selesai!')),
                                   );
                                   _loadData();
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
                                 await _activityTaskService.skipTask(task.id);
                                 if (mounted) {
                                   ScaffoldMessenger.of(context).showSnackBar(
                                     const SnackBar(content: Text('Tugas dilewati')),
                                   );
                                   _loadData();
                                 }
                               } catch (e) {
                                 if (mounted) {
                                   ScaffoldMessenger.of(context).showSnackBar(
                                     SnackBar(content: Text('Gagal melewati: $e')),
                                   );
                                 }
                               }
                             },
                             onDelete: () async {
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
                                     TextButton(
                                       onPressed: () => Navigator.pop(ctx, true),
                                       style: TextButton.styleFrom(foregroundColor: Colors.red),
                                       child: const Text('Hapus'),
                                     ),
                                   ],
                                 ),
                               );
                               
                               if (confirm == true) {
                                 try {
                                   await _activityTaskService.deleteTask(task.id);
                                   if (mounted) {
                                     ScaffoldMessenger.of(context).showSnackBar(
                                       const SnackBar(content: Text('Tugas berhasil dihapus')),
                                     );
                                     _loadData();
                                   }
                                 } catch (e) {
                                   if (mounted) {
                                     ScaffoldMessenger.of(context).showSnackBar(
                                       SnackBar(content: Text('Gagal menghapus: $e')),
                                     );
                                   }
                                 }
                               }
                             },
                           ),
                         );
                       },
                       onComplete: () async {
                         try {
                           await _activityTaskService.completeTask(task.id);
                           if (mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(
                               const SnackBar(content: Text('Tugas selesai!')),
                             );
                             _loadData();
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
                           await _activityTaskService.skipTask(task.id);
                           if (mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(
                               const SnackBar(content: Text('Tugas dilewati')),
                             );
                             _loadData();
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
                     const SizedBox(height: 24),
                   ],
  
                   // Full Schedule List
                   Text("Jadwal Hari Ini", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 12),
                   if (_schedule.isEmpty)
                     _buildEmptyState("Tidak ada jadwal hari ini")
                   else
                     ..._schedule.map((s) => _buildScheduleItem(s)),
                ],
              ),
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
          // print("PatientHomeScreen: FAB pressed. Current User: ${user?.name}, ID: ${user?.id}, PatientProfileID: ${user?.patientProfileId}");
          
          if (user?.patientProfileId == null) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                title: const Text('Profil Pasien Tidak Ditemukan'),
                content: const Text(
                  'Terjadi kesalahan data profil. Mohon logout dan login kembali untuk memperbarui data.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      await authProvider.logout();
                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    child: const Text('Logout & Perbaiki'),
                  ),
                ],
              ),
            );
            return;
          }

          Navigator.pushNamed(
            context, 
            '/camera-scan',
            arguments: user?.patientProfileId, // Pass the ID directly
          );
        },
        icon: const Icon(Icons.camera_alt_rounded),
        label: const Text('Scan Resep'),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50], 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!)
      ),
      child: Center(
        child: Text(message, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget _buildGreetingCard() {
    final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.darkAccent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selamat ${_getGreeting()}, ${user?.name ?? "Pasien"}!',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Jangan lupa minum obat hari ini',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildNextDoseCard(ScheduleItem dose) {
    // Determine time display
    String timeDisplay = dose.timeOfDay;
    if (dose.timeWindowStart.isNotEmpty && dose.timeWindowEnd.isNotEmpty) {
      timeDisplay = "${dose.timeWindowStart} - ${dose.timeWindowEnd}";
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, '/task-detail', arguments: dose).then((_) {
             _loadData(); // Reload when coming back
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                   const Icon(Icons.access_time_filled, color: AppColors.primary, size: 28),
                   const SizedBox(width: 12),
                   Text(
                     timeDisplay,
                     style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary),
                   ),
                   const Spacer(),
                   Container(
                     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                     decoration: BoxDecoration(
                       color: AppColors.primaryLight,
                       borderRadius: BorderRadius.circular(20)
                     ),
                     child: const Text("Waktunya Minum", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                   )
                ],
              ),
              const Divider(height: 32),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: dose.imageUrl.isNotEmpty
                      ? Image.network(
                          "${EnvConfig.baseUrl}${dose.imageUrl}",
                          width: 60, height: 60, fit: BoxFit.cover,
                          errorBuilder: (_,__,___) => Container(width: 60, height: 60, color: Colors.grey[200]),
                        )
                      : Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.medication)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dose.medicationName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text("${dose.dosage} • ${dose.timingRelation}")
                      ],
                    ),
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleItem(ScheduleItem s) {
     // Determine time display
     String timeDisplay = s.timeOfDay;
     if (s.timeWindowStart.isNotEmpty && s.timeWindowEnd.isNotEmpty) {
       timeDisplay = "${s.timeWindowStart} - ${s.timeWindowEnd}";
     }

     return Card(
       margin: const EdgeInsets.only(bottom: 12),
       elevation: 2,
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
       child: InkWell(
         onTap: () {
           Navigator.pushNamed(context, '/task-detail', arguments: s).then((_) {
              _loadData();
           });
         },
         borderRadius: BorderRadius.circular(12),
         child: ListTile(
           leading: Container(
             padding: const EdgeInsets.all(8),
             decoration: BoxDecoration(
               color: AppColors.lightSurface,
               borderRadius: BorderRadius.circular(8)
             ),
             child: Text(
               timeDisplay, 
               style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 12),
               textAlign: TextAlign.center,
             ),
           ),
           title: Text(s.medicationName, style: const TextStyle(fontWeight: FontWeight.bold)),
           subtitle: Text("${s.dosage} • ${s.timingRelation}"),
           trailing: _buildStatusIcon(s.todayStatus),
         ),
       ),
     );
  }

  Widget _buildStatusIcon(String status) {
    Color color;
    IconData icon;
    
    switch(status) {
      case 'completed':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'skipped':
        color = Colors.orange;
        icon = Icons.remove_circle_outline;
        break;
      case 'missed':
        color = Colors.red;
        icon = Icons.error_outline;
        break;
      default:
        color = Colors.grey;
        icon = Icons.circle_outlined;
    }

    return Icon(icon, color: color);
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Pagi';
    if (hour < 15) return 'Siang';
    if (hour < 18) return 'Sore';
    return 'Malam';
  }
}
