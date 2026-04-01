import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../services/medication_service.dart';
import '../../providers/auth_provider.dart';
import '../../models/medication_model.dart';
import '../../models/user.dart';
import '../../utils/snackbar_utils.dart';

class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;
  final MedicationService _medicationService = MedicationService();
  bool _isProcessing = true;
  String _statusText = "AI sedang membaca resep...";
  String _subStatusText = "Mohon tunggu sebentar";

  @override
  void initState() {
    super.initState();
    
    // Pulse animation for the outer circle
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Rotation animation for the icon
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Start processing after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      
      if (args is Map<String, dynamic>) {
         if (args['image'] is File) {
             _processImage(args['image'] as File, args['patientProfileId'] as String?);
         } else {
             ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(
                 content: Text(
                   'Error: Gambar tidak valid',
                   style: GoogleFonts.plusJakartaSans(),
                 ),
                 backgroundColor: Colors.red,
                 behavior: SnackBarBehavior.floating,
                 margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
               ),
             );
             Navigator.pop(context);
         }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal memuat gambar',
              style: GoogleFonts.plusJakartaSans(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
          ),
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

      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        '/scan-result',
        arguments: {
          'medications': result.medications,
          'patientProfileId': result.patientProfileId,
          'imageUrl': result.imageUrl,
          'ocrRawData': null,
        },
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      
      String errorMessage = "Gagal memproses gambar";
      String errorDetail = "Silakan coba lagi atau gunakan gambar yang lebih jelas";
      
      final errorString = e.toString().toLowerCase();
      
      // Handle authentication errors
      if (errorString.contains("auth_token_expired") || 
          errorString.contains("401") ||
          errorString.contains("unauthorized")) {
        errorMessage = "Sesi Anda telah berakhir";
        errorDetail = "Silakan login kembali untuk melanjutkan";
        
        // Show error briefly then redirect to login
        setState(() {
          _isProcessing = false;
          _statusText = errorMessage;
          _subStatusText = errorDetail;
        });
        
        // Wait 2 seconds then logout and redirect to login
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.logout();
        
        if (!mounted) return;
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
        return;
      }
      
      // Handle specific error types with user-friendly messages
      if (errorString.contains("408") || errorString.contains("timeout") || errorString.contains("timed out")) {
        errorMessage = "Waktu habis";
        errorDetail = "Koneksi internet mungkin lambat atau server sedang sibuk. Silakan coba lagi.";
      } else if (errorString.contains("500") || errorString.contains("internal server")) {
        errorMessage = "Server sedang bermasalah";
        errorDetail = "Silakan coba lagi dalam beberapa saat.";
      } else if (errorString.contains("503") || errorString.contains("service unavailable")) {
        errorMessage = "Layanan sedang sibuk";
        errorDetail = "Silakan coba lagi nanti.";
      } else if (errorString.contains("network") || errorString.contains("socketexception") || errorString.contains("connection")) {
        errorMessage = "Tidak ada koneksi internet";
        errorDetail = "Pastikan perangkat Anda terhubung ke internet dan coba lagi.";
      } else if (errorString.contains("400") || errorString.contains("bad request")) {
        errorMessage = "Gambar tidak valid";
        errorDetail = "Silakan ambil foto resep yang lebih jelas dan pastikan teks dapat terbaca.";
      } else if (errorString.contains("could not process") || errorString.contains("failed to process")) {
        errorMessage = "Gagal membaca resep";
        errorDetail = "Pastikan foto resep jelas dan teks dapat terbaca dengan baik.";
      }

      setState(() {
        _isProcessing = false;
        _statusText = errorMessage;
        _subStatusText = errorDetail;
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated Icon Container
                if (_isProcessing)
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.1),
                            AppColors.primaryLight.withOpacity(0.2),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary,
                                AppColors.darkAccent,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: RotationTransition(
                            turns: _rotateController,
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 60,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red[50],
                    ),
                    child: Icon(
                      Icons.error_outline_rounded,
                      color: Colors.red[400],
                      size: 60,
                    ),
                  ),
                
                const SizedBox(height: 40),
                
                // Status Text
                Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkAccent,
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // Sub Status Text
                Text(
                  _subStatusText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                
                if (_isProcessing) ...[
                  const SizedBox(height: 32),
                  // Loading indicator
                  SizedBox(
                    width: 200,
                    child: LinearProgressIndicator(
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Proses ini mungkin memakan waktu beberapa detik',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                
                if (!_isProcessing) ...[
                  const SizedBox(height: 32),
                  // Retry Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(
                        'Coba Lagi',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Cancel Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close_rounded),
                      label: Text(
                        'Batal',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: BorderSide(color: Colors.grey[300]!),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
