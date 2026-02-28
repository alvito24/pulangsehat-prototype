import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/user_service.dart';
import '../../services/medication_service.dart';
import '../../services/api_notification_service.dart';
import '../../services/article_service.dart';
import '../../core/config/env_config.dart';
import '../../models/dashboard_model.dart';
import '../../models/health_article.dart';
import '../../widgets/dashboard_article_card.dart';
import '../../widgets/quick_share_dialog.dart';
import '../../widgets/create_task_dialog.dart';
import '../articles/article_reader_screen.dart';
import '../articles/health_library_screen.dart';
import 'medication_detail_screen.dart';
import 'patient_health_status_screen.dart';
import 'connect_patient_screen.dart';

class CaregiverHomeScreen extends StatefulWidget {
  const CaregiverHomeScreen({super.key});

  @override
  State<CaregiverHomeScreen> createState() => _CaregiverHomeScreenState();
}

class _CaregiverHomeScreenState extends State<CaregiverHomeScreen> {
  final MedicationService _medicationService = MedicationService();
  final UserService _userService = UserService();
  final ApiNotificationService _notificationService = ApiNotificationService();
  final ArticleService _articleService = ArticleService();
  
  bool _isLoading = true;
  List<ScheduleItem> _upcomingSchedules = [];
  List<PatientData> _patients = [];
  List<HealthArticle> _recommendedArticles = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // print("Fetching caregiver dashboard...");
    try {
      final dashboard = await _medicationService.getCaregiverDashboard();
      
      // Load article recommendations
      List<HealthArticle> articles = [];
      try {
        articles = await _articleService.getRecommendations(limit: 5);
      } catch (e) {
        debugPrint("Error loading article recommendations: $e");
      }
      
      if (mounted) {
        // print("Dashboard Data: Upcoming=${dashboard.upcomingSchedules.length}, Patients=${dashboard.patients.length}");

        setState(() {
          _upcomingSchedules = dashboard.upcomingSchedules;
          _patients = dashboard.patients;
          _recommendedArticles = articles;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading home data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Caregiver'),
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ConnectPatientScreen(),
            ),
          );
          // Reload data if connection was successful
          if (result == true) {
            setState(() => _isLoading = true);
            _loadData();
          }
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Pasien'),
        backgroundColor: AppColors.primary,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: () async {
               await _loadData();
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Section 1: Upcoming Schedules (Horizontal)
                  Text(
                    'Jadwal Terdekat',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 140,
                    child: _upcomingSchedules.isEmpty
                      ? _buildEmptyState('Tidak ada jadwal terdekat')
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _upcomingSchedules.length,
                          itemBuilder: (context, index) {
                            return _buildUpcomingCard(_upcomingSchedules[index]);
                          },
                        ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Article Recommendations Section
                  if (_recommendedArticles.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Artikel Kesehatan',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const HealthLibraryScreen()),
                            );
                          },
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._recommendedArticles.map((article) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DashboardArticleCard(
                        article: article,
                        showShareButton: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArticleReaderScreen(article: article),
                            ),
                          );
                        },
                        onShare: () async {
                          // Get patient list for sharing
                          try {
                            final patients = await _userService.getCaregiverPatients();
                            if (!mounted) return;
                            
                            showDialog(
                              context: context,
                              builder: (_) => QuickShareDialog(
                                article: article,
                                patients: patients,
                                onShare: (patientId, notes) async {
                                  try {
                                    await _articleService.shareArticle(
                                      article.id,
                                      patientId: patientId,
                                      caregiverNote: notes,
                                    );
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Artikel berhasil dibagikan')),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Gagal membagikan: $e')),
                                      );
                                    }
                                  }
                                },
                              ),
                            );
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Gagal memuat daftar pasien: $e')),
                              );
                            }
                          }
                        },
                      ),
                    )),
                    const SizedBox(height: 24),
                  ],
                  
                  // Section 2: Patient Breakdown (Vertical)
                  Text(
                    'Daftar Pasien',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  if (_patients.isEmpty)
                    _buildEmptyState('Belum ada pasien')
                  else
                    ..._patients.map((patient) => _buildPatientExpansionTile(patient)),
  
                  const SizedBox(height: 80), // Bottom padding
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildUpcomingCard(ScheduleItem schedule) {
    // Determine time display
    String timeDisplay = schedule.timeOfDay;
    if (schedule.timeWindowStart.isNotEmpty && schedule.timeWindowEnd.isNotEmpty) {
      timeDisplay = "${schedule.timeWindowStart} - ${schedule.timeWindowEnd}";
    }

    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: AppColors.primary,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8)
                ),
                child: Text(
                  timeDisplay, 
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)
                ),
              ),
              const Spacer(),
              Text(
                schedule.medicationName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Pasien: ${schedule.patientName ?? "Unknown"}',
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              ),
              Text(
                'Dos: ${schedule.dosage}',
                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientExpansionTile(PatientData data) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.lightSurface,
          child: const Icon(Icons.person, color: AppColors.primary),
        ),
        title: Text(data.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${data.schedules.length} Jadwal • ${data.medications.length} Obat'),
        children: [
           // Action Buttons
           Padding(
             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
             child: Row(
               children: [
                 Expanded(
                   child: ElevatedButton.icon(
                     onPressed: () {
                       Navigator.push(
                         context,
                         MaterialPageRoute(
                           builder: (_) => PatientHealthStatusScreen(
                             patientUserId: data.userId,
                             patientName: data.name,
                           ),
                         ),
                       );
                     },
                     icon: const Icon(Icons.health_and_safety, size: 18),
                     label: const Text('Status Kesehatan'),
                     style: ElevatedButton.styleFrom(
                       padding: const EdgeInsets.symmetric(vertical: 12),
                       backgroundColor: AppColors.primary,
                       foregroundColor: Colors.white,
                     ),
                   ),
                 ),
                 const SizedBox(width: 8),
                 ElevatedButton(
                   onPressed: () => _showSendReminderDialog(data.userId, data.name),
                   style: ElevatedButton.styleFrom(
                     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                     backgroundColor: Colors.orange,
                     foregroundColor: Colors.white,
                   ),
                   child: const Icon(Icons.notifications_active, size: 20),
                 ),
               ],
             ),
           ),
           const Divider(),
           ...data.schedules.map((schedule) {
             String timeDisplay = schedule.timeOfDay;
             if (schedule.timeWindowStart.isNotEmpty && schedule.timeWindowEnd.isNotEmpty) {
               timeDisplay = "${schedule.timeWindowStart} - ${schedule.timeWindowEnd}";
             }

             return ListTile(
               contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
               dense: true,
               leading: const Icon(Icons.access_time, size: 16, color: Colors.grey),
               title: Text('$timeDisplay - ${schedule.medicationName}'),
               subtitle: Text('${schedule.dosage} • ${schedule.timingRelation}'),
             );
           }),
           if (data.medications.isNotEmpty) ...[
             const Divider(),
             const Padding(
               padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
               child: Align(
                 alignment: Alignment.centerLeft,
                 child: Text('Daftar Obat (Ketuk untuk Edit)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
               ),
             ),
             ...data.medications.map((med) {
               return ListTile(
                 dense: true,
                 leading: const Icon(Icons.medication, size: 16, color: AppColors.primary),
                 title: Text(med.name),
                 subtitle: Text(med.dosage),
                 trailing: const Icon(Icons.edit_note, size: 16, color: Colors.blueGrey),
                 onTap: () async {
                   final result = await Navigator.push(
                     context,
                     MaterialPageRoute(builder: (_) => MedicationDetailScreen(medication: med)),
                   );
                   if (result == true) {
                     setState(() => _isLoading = true);
                     _loadData();
                   }
                 },
               );
             }),
           ],
           Padding(
             padding: const EdgeInsets.all(8.0),
             child: TextButton.icon(
               onPressed: () => _showPairingCode(context, data.id),
               icon: const Icon(Icons.link),
               label: const Text('Lihat Kode Pairing'),
             ),
           )
        ],
      ),
    );
  }


  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.calendar_today_outlined, size: 32, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showPairingCode(BuildContext context, String patientProfileId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final result = await _medicationService.generatePairingCode(patientProfileId);
      Navigator.pop(context); // Pop loader

      final code = result.pairingCode;
      // final expiresAt = result.expiresAt;

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kode Pairing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Berikan kode ini kepada pasien untuk menghubungkan aplikasi:'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Kode berlaku selama 15 menit',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Pop loader
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat kode: $e')),
      );
    }
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  void _showSendReminderDialog(String patientUserId, String patientName) async {
    final TextEditingController messageController = TextEditingController();
    String reminderType = 'general'; // 'general' or 'medication'
    String? selectedScheduleId;
    List<dynamic> missedSchedules = [];
    bool isLoadingMissed = false;

    // Fetch missed schedules for medication option
    Future<void> fetchMissedSchedules(StateSetter setState) async {
      setState(() => isLoadingMissed = true);
      try {
        final healthStatus = await _userService.getPatientHealthStatus(patientUserId);
        setState(() {
          missedSchedules = healthStatus.missedSchedules;
          isLoadingMissed = false;
        });
      } catch (e) {
        // print('Error fetching missed schedules: $e');
        setState(() => isLoadingMissed = false);
      }
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Kirim Pengingat'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kirim pengingat ke $patientName',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Reminder type selection
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'general',
                          label: Text('Umum'),
                          icon: Icon(Icons.notifications, size: 16),
                        ),
                        ButtonSegment(
                          value: 'medication',
                          label: Text('Obat Terlewat'),
                          icon: Icon(Icons.medication, size: 16),
                        ),
                      ],
                      selected: {reminderType},
                      onSelectionChanged: (Set<String> newSelection) {
                        setState(() {
                          reminderType = newSelection.first;
                          selectedScheduleId = null;
                          if (reminderType == 'medication' && missedSchedules.isEmpty && !isLoadingMissed) {
                            fetchMissedSchedules(setState);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Show missed medications if medication type is selected
                    if (reminderType == 'medication') ...[
                      if (isLoadingMissed) ...[
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      ] else if (missedSchedules.isEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green.shade700),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Tidak ada obat terlewat hari ini',
                                  style: TextStyle(color: Colors.green.shade700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'Pilih obat yang terlewat:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: missedSchedules.map((schedule) {
                              return RadioListTile<String>(
                                dense: true,
                                title: Text(schedule.medicationName),
                                subtitle: Text(
                                  '${schedule.dosage} • ${schedule.scheduledTime}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                value: schedule.scheduleId,
                                groupValue: selectedScheduleId,
                                onChanged: (value) {
                                  setState(() {
                                    selectedScheduleId = value;
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                    
                    // Custom message field
                    TextField(
                      controller: messageController,
                      decoration: InputDecoration(
                        labelText: 'Pesan (opsional)',
                        hintText: reminderType == 'medication' 
                            ? 'Contoh: Jangan lupa minum obat ya!'
                            : 'Contoh: Sudah waktunya minum obat',
                        border: const OutlineInputBorder(),
                        helperText: 'Kosongkan untuk menggunakan pesan default',
                        helperMaxLines: 2,
                      ),
                      maxLines: 3,
                      maxLength: 200,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    // Validate medication type selection
                    if (reminderType == 'medication' && missedSchedules.isNotEmpty && selectedScheduleId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Pilih obat yang terlewat terlebih dahulu'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    Navigator.of(dialogContext).pop();
                
                // Show loading
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 16),
                        Text('Mengirim pengingat...'),
                      ],
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );

                try {
                  await _notificationService.sendManualReminder(
                    patientUserId: patientUserId,
                    message: messageController.text.trim().isEmpty 
                        ? null 
                        : messageController.text.trim(),
                    scheduleId: reminderType == 'medication' ? selectedScheduleId : null,
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Pengingat berhasil dikirim ke $patientName'),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.error, color: Colors.white),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Gagal mengirim pengingat: ${e.toString()}'),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.send),
              label: const Text('Kirim'),
            ),
          ],
        );
      },
    );
    },
    );
  }
}
