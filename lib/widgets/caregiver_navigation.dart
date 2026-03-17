import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';
import '../core/config/env_config.dart';
import '../screens/caregiver/caregiver_home_screen.dart';
import '../screens/caregiver/patient_health_status_screen.dart';
import '../screens/caregiver/connect_patient_screen.dart';
import '../screens/patient/patient_selection_screen.dart';
import '../screens/report/report_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../services/user_service.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';

/// Caregiver bottom navigation with 5-tab structure and FAB.
///
/// Tab structure:
///   1. Monitor: Caregiver dashboard overview
///   2. Pasien: List of connected patients
///   3. FAB (Center): Scan prescription for patient
///   4. Laporan: Medical reports
///   5. Profil: User profile
class CaregiverNavigation extends StatefulWidget {
  const CaregiverNavigation({super.key});

  @override
  State<CaregiverNavigation> createState() => _CaregiverNavigationState();
}

class _CaregiverNavigationState extends State<CaregiverNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const CaregiverHomeScreen(),
    const _PatientListScreen(),
    const PatientSelectionScreen(), // Scan screen (FAB)
    const ReportScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initializeNotificationService();
  }

  Future<void> _initializeNotificationService() async {
    try {
      debugPrint('[CaregiverNavigation] Initializing NotificationService...');
      await NotificationService().init();
      
      final socket = NotificationService().socket;
      if (socket != null && socket.connected) {
        debugPrint('[CaregiverNavigation] ✅ NotificationService initialized');
      } else {
        debugPrint('[CaregiverNavigation] ⚠️  Socket not connected after init');
      }
    } catch (e) {
      debugPrint('[CaregiverNavigation] ❌ Failed to init NotificationService: $e');
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        floatingActionButton: _buildFAB(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: _buildBottomNavigationBar(),
      ),
    );
  }

  Widget _buildFAB() {
    final isActive = _currentIndex == 2;
    
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7E0B48), // Deep magenta
            Color(0xFFE41482), // Lighter magenta
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7E0B48).withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onTabTapped(2),
          customBorder: const CircleBorder(),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: BottomAppBar(
        color: Colors.transparent,
        elevation: 0,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: SizedBox(
          height: 65,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.monitor_heart_outlined,
                activeIcon: Icons.monitor_heart_rounded,
                label: 'Monitor',
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.people_outline_rounded,
                activeIcon: Icons.people_rounded,
                label: 'Pasien',
              ),
              const SizedBox(width: 64), // Space for FAB
              _buildNavItem(
                index: 3,
                icon: Icons.assessment_outlined,
                activeIcon: Icons.assessment_rounded,
                label: 'Laporan',
              ),
              _buildNavItem(
                index: 4,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isActive = _currentIndex == index;
    const activeColor = Color(0xFF7E0B48); // Deep magenta
    final inactiveColor = Colors.grey[600];
    
    return Expanded(
      child: InkWell(
        onTap: () => _onTabTapped(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? activeColor : inactiveColor,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Patient List Screen - Shows all connected patients with monitoring status
class _PatientListScreen extends StatefulWidget {
  const _PatientListScreen();

  @override
  State<_PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<_PatientListScreen> {
  final UserService _userService = UserService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _patients = [];
  Map<String, Map<String, dynamic>> _patientCompliance = {};
  Map<String, bool> _patientLoadingStates = {}; // Per-patient loading states
  Map<String, String?> _patientErrors = {}; // Per-patient error states
  String? _error;
  bool _missedMedicationAlert = true;
  bool _stockReminderAlert = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _setupWebSocketListener();
  }

  void _setupWebSocketListener() {
    final socket = NotificationService().socket;
    if (socket != null) {
      socket.on('patient:connected', (data) {
        debugPrint('[PatientList] Patient connected event received: $data');
        _loadPatients();
      });
      
      // Listen for medication updates to refresh compliance data
      socket.on('medication:status-update', (data) {
        debugPrint('[PatientList] Medication status updated, refreshing compliance data');
        _loadComplianceData(forceRefresh: true);
      });
    }
  }

  Future<void> _loadPatients() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load patients list first
      final patients = await _userService.getCaregiverPatients();
      
      if (mounted) {
        setState(() {
          _patients = patients;
          _isLoading = false;
          // Initialize loading states for each patient
          _patientLoadingStates = {
            for (final patient in patients) patient['id']: false
          };
          _patientErrors = {
            for (final patient in patients) patient['id']: null
          };
        });
      }
      
      // Load compliance data (with caching)
      await _loadComplianceData();
      
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadComplianceData({bool forceRefresh = false}) async {
    try {
      Map<String, Map<String, dynamic>>? complianceData;
      
      // Try to get cached data first (unless force refresh)
      if (!forceRefresh) {
        complianceData = await CacheService.getCachedPatientsCompliance();
        if (complianceData != null) {
          debugPrint('[PatientList] Using cached compliance data');
          if (mounted) {
            setState(() {
              _patientCompliance = complianceData!;
            });
          }
          return;
        }
      }
      
      debugPrint('[PatientList] Fetching fresh compliance data');
      
      // Set all patients to loading state
      if (mounted) {
        setState(() {
          for (final patient in _patients) {
            _patientLoadingStates[patient['id']] = true;
            _patientErrors[patient['id']] = null;
          }
        });
      }
      
      // Try batch API first
      try {
        complianceData = await _userService.getBatchPatientsCompliance();
        
        // Cache the successful result
        await CacheService.cachePatientsCompliance(complianceData);
        
        if (mounted) {
          setState(() {
            _patientCompliance = complianceData!;
            // Clear all loading states
            for (final patient in _patients) {
              _patientLoadingStates[patient['id']] = false;
            }
          });
        }
        
      } catch (batchError) {
        debugPrint('[PatientList] Batch API failed, falling back to individual calls: $batchError');
        
        // Fallback to individual API calls
        final individualComplianceData = <String, Map<String, dynamic>>{};
        
        for (final patient in _patients) {
          final patientId = patient['id'] as String;
          final patientProfileId = patient['patientProfileId'] as String?;
          
          if (patientProfileId != null) {
            try {
              final compliance = await _userService.getPatientCompliance(patientProfileId);
              individualComplianceData[patientId] = compliance;
              
              if (mounted) {
                setState(() {
                  _patientCompliance[patientId] = compliance;
                  _patientLoadingStates[patientId] = false;
                  _patientErrors[patientId] = null;
                });
              }
              
            } catch (e) {
              debugPrint('Failed to load compliance for patient $patientId: $e');
              
              if (mounted) {
                setState(() {
                  _patientLoadingStates[patientId] = false;
                  _patientErrors[patientId] = 'Failed to load data';
                  // Set default values
                  _patientCompliance[patientId] = {
                    'completed': 0,
                    'missed': 0,
                    'skipped': 0,
                    'pending': 0,
                    'total': 0,
                    'compliancePercentage': 0,
                  };
                });
              }
            }
          }
        }
        
        // Cache whatever we managed to get
        if (individualComplianceData.isNotEmpty) {
          await CacheService.cachePatientsCompliance(individualComplianceData);
        }
      }
      
    } catch (e) {
      debugPrint('[PatientList] Failed to load compliance data: $e');
      
      if (mounted) {
        setState(() {
          // Clear all loading states and set errors
          for (final patient in _patients) {
            _patientLoadingStates[patient['id']] = false;
            _patientErrors[patient['id']] = 'Failed to load';
          }
        });
      }
    }
  }

  Future<void> _retryPatientCompliance(String patientId, String patientProfileId) async {
    setState(() {
      _patientLoadingStates[patientId] = true;
      _patientErrors[patientId] = null;
    });
    
    try {
      final compliance = await _userService.getPatientCompliance(patientProfileId);
      
      if (mounted) {
        setState(() {
          _patientCompliance[patientId] = compliance;
          _patientLoadingStates[patientId] = false;
        });
      }
      
      // Update cache with new data
      final currentCache = await CacheService.getCachedPatientsCompliance() ?? {};
      currentCache[patientId] = compliance;
      await CacheService.cachePatientsCompliance(currentCache);
      
    } catch (e) {
      if (mounted) {
        setState(() {
          _patientLoadingStates[patientId] = false;
          _patientErrors[patientId] = 'Retry failed';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildErrorState()
                : RefreshIndicator(
                    onRefresh: () async {
                      await CacheService.clearPatientsComplianceCache();
                      await _loadPatients();
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 16), // Top padding
                          _buildHeader(),
                          _buildConnectButton(),
                          _buildPatientSection(),
                          _buildNotificationSettings(),
                          const SizedBox(height: 100), // Bottom padding for navbar
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7E0B48), // Deep magenta
            Color(0xFF4A0629), // Dark accent
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7E0B48).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Pemantauan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pantau dan kelola kepatuhan minum obat keluarga Anda.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.white.withOpacity(0.9),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: OutlinedButton.icon(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ConnectPatientScreen(),
            ),
          );
          if (result == true) {
            _loadPatients();
          }
        },
        icon: const Icon(Icons.person_add_rounded, size: 24),
        label: Text(
          'Hubungkan Pasien Baru',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF7E0B48), // Deep magenta
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: const BorderSide(
            color: Color(0xFF7E0B48), // Deep magenta
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildPatientSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daftar Pasien Dipantau',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.darkAccent,
            ),
          ),
          const SizedBox(height: 16),
          if (_patients.isEmpty)
            _buildEmptyState()
          else
            ..._patients.asMap().entries.map((entry) {
              final index = entry.key;
              final patient = entry.value;
              return _buildPatientCard(patient, index);
            }),
        ],
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient, int index) {
    final patientProfile = patient['patientProfile'] as Map<String, dynamic>?;
    final patientName = patient['name'] as String? ?? 'Pasien';
    final patientUserId = patient['id'] as String;
    final patientProfileId = patient['patientProfileId'] as String?;
    final profileImage = patient['profileImage'] as String?;
    
    // Get loading and error states
    final isLoading = _patientLoadingStates[patientUserId] ?? false;
    final error = _patientErrors[patientUserId];
    
    // Get real compliance data
    final compliance = _patientCompliance[patientUserId] ?? {};
    final completed = compliance['completed'] as int? ?? 0;
    final total = compliance['total'] as int? ?? 0;
    final compliancePercentage = compliance['compliancePercentage'] as int? ?? 0;
    final missed = compliance['missed'] as int? ?? 0;
    final pending = compliance['pending'] as int? ?? 0;
    
    // Determine status display based on real data
    String statusText = '';
    String statusValue = '';
    Color statusColor = AppColors.primary;
    
    if (error != null) {
      statusText = 'Error';
      statusValue = error;
      statusColor = Colors.red;
    } else if (isLoading) {
      statusText = 'Loading...';
      statusValue = '';
      statusColor = Colors.grey;
    } else if (total == 0) {
      statusText = 'Belum Ada Jadwal';
      statusValue = 'Hari Ini';
    } else if (missed > 0) {
      statusText = 'Obat Terlewat';
      statusValue = '$missed dari $total';
      statusColor = Colors.red;
    } else if (pending > 0) {
      statusText = 'Menunggu';
      statusValue = '$pending obat';
    } else {
      statusText = 'Kepatuhan Hari Ini';
      statusValue = 'Selesai ($completed/$total)';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: error == null ? () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PatientHealthStatusScreen(
                patientUserId: patientUserId,
                patientName: patientName,
              ),
            ),
          );
        } : null,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            // Profile Image - Use real image if available
            _buildProfileAvatar(patientName, profileImage),
            const SizedBox(width: 12),
            // Patient Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          patientName,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkAccent,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4D6E4), // Light pink
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Synced',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF7E0B48),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _getRelationText(index),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          statusText,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                      if (isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (error != null && patientProfileId != null)
                        InkWell(
                          onTap: () => _retryPatientCompliance(patientUserId, patientProfileId),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.refresh, size: 12, color: Colors.red),
                                const SizedBox(width: 4),
                                Text(
                                  'Retry',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Text(
                          statusValue,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(String patientName, String? profileImage) {
    if (profileImage != null && profileImage.isNotEmpty) {
      // Use real profile image
      final imageUrl = profileImage.startsWith('http') 
          ? profileImage 
          : '${EnvConfig.baseUrl}$profileImage';
      
      return CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.primaryLight,
        child: ClipOval(
          child: Image.network(
            imageUrl,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // Fallback to initials if image fails to load
              return Text(
                patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              );
            },
          ),
        ),
      );
    } else {
      // Fallback to initials
      return CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.primaryLight,
        child: Text(
          patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      );
    }
  }

  String _getRelationText(int index) {
    // Mock relations for demo - in real app, store in database
    switch (index % 3) {
      case 0:
        return 'Kakak';
      case 1:
        return 'Ayah';
      case 2:
        return 'Adik';
      default:
        return 'Keluarga';
    }
  }

  Widget _buildNotificationSettings() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengaturan Notifikasi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.darkAccent,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _buildNotificationToggle(
                  icon: Icons.notifications_active_rounded,
                  title: 'Peringatan Obat Terlewat (>30 Menit)',
                  value: _missedMedicationAlert,
                  onChanged: (value) {
                    setState(() {
                      _missedMedicationAlert = value;
                    });
                  },
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Colors.grey[200],
                  indent: 16,
                  endIndent: 16,
                ),
                _buildNotificationToggle(
                  icon: Icons.event_note_rounded,
                  title: 'Pengingat Stok Obat & Kontrol',
                  value: _stockReminderAlert,
                  onChanged: (value) {
                    setState(() {
                      _stockReminderAlert = value;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationToggle({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF7E0B48),
            activeTrackColor: const Color(0xFFE41482).withOpacity(0.5),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Gagal memuat data',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Terjadi kesalahan',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadPatients,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Belum Ada Pasien',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap tombol di atas untuk menghubungkan pasien baru',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}

