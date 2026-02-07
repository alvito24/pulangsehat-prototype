import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/caregiver/caregiver_home_screen.dart';
import '../screens/caregiver/patient_health_status_screen.dart';
import '../screens/patient/patient_selection_screen.dart';
import '../screens/articles/health_library_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../services/user_service.dart';
import '../services/notification_service.dart';

class CaregiverNavigation extends StatefulWidget {
  const CaregiverNavigation({super.key});

  @override
  State<CaregiverNavigation> createState() => _CaregiverNavigationState();
}

class _CaregiverNavigationState extends State<CaregiverNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const CaregiverHomeScreen(),
    const _PatientStatusScreen(),
    const HealthLibraryScreen(),
    const PatientSelectionScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initializeNotificationService();
  }

  Future<void> _initializeNotificationService() async {
    try {
      debugPrint('[CaregiverNavigation] ========================================');
      debugPrint('[CaregiverNavigation] Initializing NotificationService...');
      debugPrint('[CaregiverNavigation] Current time: ${DateTime.now()}');
      
      await NotificationService().init();
      
      final socket = NotificationService().socket;
      debugPrint('[CaregiverNavigation] Socket status after init:');
      debugPrint('[CaregiverNavigation]   - Socket exists: ${socket != null}');
      debugPrint('[CaregiverNavigation]   - Socket connected: ${socket?.connected}');
      debugPrint('[CaregiverNavigation]   - Socket ID: ${socket?.id}');
      
      if (socket != null && socket.connected) {
        debugPrint('[CaregiverNavigation] ✅ NotificationService initialized successfully');
      } else {
        debugPrint('[CaregiverNavigation] ⚠️  NotificationService initialized but socket not connected');
      }
      debugPrint('[CaregiverNavigation] ========================================');
    } catch (e, stackTrace) {
      debugPrint('[CaregiverNavigation] ========================================');
      debugPrint('[CaregiverNavigation] ❌ Failed to initialize NotificationService');
      debugPrint('[CaregiverNavigation] Error: $e');
      debugPrint('[CaregiverNavigation] Stack trace: $stackTrace');
      debugPrint('[CaregiverNavigation] ========================================');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent back button from going to login/register
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowMedium,
              blurRadius: 10,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.monitor_heart_outlined),
              activeIcon: Icon(Icons.monitor_heart_rounded),
              label: 'Status',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.library_books_outlined),
              activeIcon: Icon(Icons.library_books_rounded),
              label: 'Artikel',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.camera_alt_outlined),
              activeIcon: Icon(Icons.camera_alt_rounded),
              label: 'Scan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _PatientStatusScreen extends StatefulWidget {
  const _PatientStatusScreen();

  @override
  State<_PatientStatusScreen> createState() => _PatientStatusScreenState();
}

class _PatientStatusScreenState extends State<_PatientStatusScreen> {
  final UserService _userService = UserService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _patients = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _setupWebSocketListener();
  }

  void _setupWebSocketListener() {
    // Listen for patient connection events
    final socket = NotificationService().socket;
    if (socket != null) {
      socket.on('patient:connected', (data) {
        debugPrint('[PatientStatus] Patient connected event received: $data');
        // Refresh patient list
        _loadPatients();
      });
    }
  }

  Future<void> _loadPatients() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final patients = await _userService.getCaregiverPatients();
      if (mounted) {
        setState(() {
          _patients = patients;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Pasien'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPatients,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : _patients.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: _loadPatients,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _patients.length,
                        itemBuilder: (context, index) {
                          final patient = _patients[index];
                          return _buildPatientCard(patient);
                        },
                      ),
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
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Terjadi kesalahan',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadPatients,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Belum Ada Pasien',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Anda belum memiliki pasien yang terdaftar',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient) {
    final patientProfile = patient['patientProfile'] as Map<String, dynamic>?;
    final patientName = patient['name'] as String? ?? 'Pasien';
    final patientUserId = patient['id'] as String; // Now this is the User ID
    final dateOfBirth = patientProfile?['dateOfBirth'] as String?;
    
    int? age;
    if (dateOfBirth != null) {
      try {
        final dob = DateTime.parse(dateOfBirth);
        age = DateTime.now().year - dob.year;
      } catch (e) {
        // Ignore parsing errors
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PatientHealthStatusScreen(
                patientUserId: patientUserId,
                patientName: patientName,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patientName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (age != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '$age tahun',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
