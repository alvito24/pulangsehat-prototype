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
        debugPrint('[PatientSelection] Patient connected event received: $data');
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
      appBar: AppBar(
        title: const Text('Pilih Pasien'),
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
        child: Text('Belum ada pasien yang terhubung.\nSilakan hubungkan perangkat terlebih dahulu.', textAlign: TextAlign.center),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _patients.length,
      itemBuilder: (context, index) {
        final patient = _patients[index];
        final name = patient['name'] ?? 'Tanpa Nama';
        final relation = 'Pasien'; // Backend doesn't support relation yet

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
            ),
            title: Text(name),
            subtitle: Text(relation),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // print('[PatientSelection] Selected patient: $name');
              // print('[PatientSelection] Patient data: $patient');
              // print('[PatientSelection] patientProfileId: ${patient['patientProfileId']}');
              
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
