import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'camera_scan_screen.dart';
import '../../services/user_service.dart';
import '../../services/notification_service.dart';

class PatientSelectionScreen extends StatefulWidget {
  const PatientSelectionScreen({super.key});

  @override
  State<PatientSelectionScreen> createState() => _PatientSelectionScreenState();
}

class _PatientSelectionScreenState extends State<PatientSelectionScreen> {
  final UserService _userService = UserService();
  final NotificationService _notificationService = NotificationService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _patients = [];
  String? _error;
  StreamSubscription? _patientConnectedSubscription;

  @override
  void initState() {
    super.initState();
    _fetchPatients();
    _setupWebSocketListener();
  }

  @override
  void dispose() {
    _patientConnectedSubscription?.cancel();
    super.dispose();
  }

  void _setupWebSocketListener() {
    // Listen for patient connection events
    final socket = _notificationService.socket;
    if (socket != null) {
      socket.on('patient:connected', (data) {
        debugPrint(
          '[PatientSelection] Patient connected event received: $data',
        );
        // Refresh patient list
        _fetchPatients();
      });
    }
  }

  Future<void> _fetchPatients() async {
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
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,

        title: const Text(
          'Scan Resep Dokter',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: $_error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() => _isLoading = true);
                _fetchPatients();
              },
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_patients.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada pasien yang terhubung.\nSilakan hubungkan perangkat terlebih dahulu.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _patients.length,
      itemBuilder: (context, index) {
        final patient = _patients[index];
        final name = patient['name'] ?? 'Tanpa Nama';
        final relation = 'Pasien'; // Backend doesn't support relation yet

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            title: Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            subtitle: Text(
              relation,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            trailing: Icon(
              Icons.chevron_right,
              color: Colors.grey[400],
              size: 24,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CameraScanScreen(
                    patientProfileId: patient['patientProfileId'] as String?,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
