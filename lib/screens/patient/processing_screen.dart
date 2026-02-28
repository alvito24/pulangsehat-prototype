import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../services/medication_service.dart';
import '../../providers/auth_provider.dart';
import '../../models/medication_model.dart';
import '../../models/user.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final MedicationService _medicationService = MedicationService();
  bool _isProcessing = true;
  String _statusText = "AI sedang membaca resep...";

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Start processing after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // print("ProcessingScreen: Initialized");
      final args = ModalRoute.of(context)?.settings.arguments;
      // print("ProcessingScreen: Args type: ${args.runtimeType}");
      // print("ProcessingScreen: Args: $args");
      
      if (args is Map<String, dynamic>) { // Removed '&& args['image'] is File' check for debugging
         if (args['image'] is File) {
             // print("ProcessingScreen: Image is valid File");
             _processImage(args['image'] as File, args['patientProfileId'] as String?);
         } else {
             // print("ProcessingScreen: Image argument is NOT a File. It is ${args['image'].runtimeType}");
             ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(content: Text('Error: Gambar tidak valid (${args['image'].runtimeType})')),
             );
             Navigator.pop(context);
         }
      } else {
        // print("ProcessingScreen: Args invalid");
        // Handle missing arguments: Show message and go back
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat gambar (Argumen tidak valid).')),
        );
        Navigator.pop(context);
      }
    });
  }

  Future<void> _processImage(File image, String? passedPatientId) async {
    try {
      // Logic: Use passed ID (Caregiver flow) -> Fallback to Auth ID (Patient flow)
      String? patientProfileId = passedPatientId;
      
      if (patientProfileId == null) {
         final authProvider = Provider.of<AuthProvider>(context, listen: false);
         patientProfileId = authProvider.currentUser?.patientProfileId;
      }

      if (patientProfileId == null) {
        // Check if user is caregiver
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final isCaregiver = authProvider.currentUser?.role == UserRole.caregiver;
        
        if (isCaregiver) {
          throw Exception('Silakan pilih pasien terlebih dahulu dari dashboard caregiver.');
        } else {
          throw Exception('Profil pasien tidak ditemukan. Silakan login ulang.');
        }
      }

      final result = await _medicationService.scanMedication(image, patientProfileId);
      // result is ScanResponseModel

      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        '/scan-result', // Navigate to new list screen
        arguments: {
          'medications': result.medications, // List<ScanMedicationItem>
          'patientProfileId': result.patientProfileId,
          'imageUrl': result.imageUrl,
          'ocrRawData': null,
        },
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      // print('Processing Error: $e');
      // print('Stack Trace: $stackTrace');
      
      String errorMessage = "Gagal memproses gambar:\n$e";
      
      // Better user message for timeouts or overload
      if (e.toString().contains("408") || e.toString().contains("timed out")) {
        errorMessage = "Waktu habis. Koneksi internet mungkin lambat atau server sedang sibuk.\n\nSilakan coba ambil gambar yang lebih jelas atau coba lagi nanti.";
      } else if (e.toString().contains("Service Unavailable") || e.toString().contains("could not process")) {
        errorMessage = "Sistem sedang sibuk. Mohon upload ulang gambar atau gunakan gambar lain.";
      }

      setState(() {
        _isProcessing = false;
        _statusText = errorMessage;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isProcessing)
              RotationTransition(
                turns: _controller,
                child: Container(
                  width: 80,
                  height: 80,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              )
            else
              const Icon(
                Icons.error_outline,
                color: Colors.white,
                size: 80,
              ),
            
            const SizedBox(height: 32),
            
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            
            if (!_isProcessing)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                  ),
                  child: const Text('Upload Ulang / Coba Lagi'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
