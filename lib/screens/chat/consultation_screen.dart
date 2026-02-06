import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/consultation_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/consultation_message_list.dart';
import '../../widgets/consultation_input.dart';
import '../../widgets/connection_status_banner.dart';

/// Main screen for medical consultation feature
/// 
/// Displays:
/// - Connection status banner (when disconnected)
/// - Message list with chat history
/// - Input field for sending messages
class ConsultationScreen extends StatefulWidget {
  const ConsultationScreen({Key? key}) : super(key: key);

  @override
  State<ConsultationScreen> createState() => _ConsultationScreenState();
}

class _ConsultationScreenState extends State<ConsultationScreen> {
  bool _isInitializing = true;
  String? _initError;
  Timer? _initTimeout;
  String? _lastErrorMessage;

  @override
  void initState() {
    super.initState();
    _initializeConsultation();
  }
  
  @override
  void dispose() {
    _initTimeout?.cancel();
    super.dispose();
  }

  Future<void> _initializeConsultation() async {
    setState(() {
      _isInitializing = true;
      _initError = null;
    });
    
    // Set timeout for initialization (15 seconds)
    _initTimeout?.cancel();
    _initTimeout = Timer(const Duration(seconds: 15), () {
      if (_isInitializing) {
        setState(() {
          _isInitializing = false;
          _initError = 'Koneksi timeout. Silakan coba lagi.';
        });
        debugPrint('[ConsultationScreen] Initialization timeout');
      }
    });
    
    try {
      debugPrint('[ConsultationScreen] Starting initialization...');
      
      final provider = context.read<ConsultationProvider>();
      
      // Initialize NotificationService first to ensure socket is ready
      debugPrint('[ConsultationScreen] Initializing NotificationService...');
      
      try {
        await NotificationService().init();
      } catch (e) {
        debugPrint('[ConsultationScreen] NotificationService init failed: $e');
        _initTimeout?.cancel();
        setState(() {
          _isInitializing = false;
          _initError = 'Gagal menghubungkan ke server: ${e.toString().replaceAll('Exception: ', '')}';
        });
        return;
      }
      
      // Get socket from NotificationService
      final socket = NotificationService().socket;
      debugPrint('[ConsultationScreen] Socket status: ${socket != null ? (socket.connected ? "Connected" : "Not connected") : "Null"}');
      
      if (socket == null) {
        _initTimeout?.cancel();
        setState(() {
          _isInitializing = false;
          _initError = 'Socket tidak tersedia. Silakan coba lagi.';
        });
        debugPrint('[ConsultationScreen] ERROR: Socket is null after NotificationService init');
        return;
      }
      
      if (!socket.connected) {
        _initTimeout?.cancel();
        setState(() {
          _isInitializing = false;
          _initError = 'Socket tidak terhubung. Periksa koneksi internet Anda.';
        });
        debugPrint('[ConsultationScreen] ERROR: Socket is not connected');
        return;
      }
      
      debugPrint('[ConsultationScreen] Initializing provider with socket...');
      provider.initialize(socket);
      
      debugPrint('[ConsultationScreen] Loading history...');
      provider.loadHistory();
      
      // Wait a bit for history to load
      await Future.delayed(const Duration(milliseconds: 500));
      
      _initTimeout?.cancel();
      setState(() {
        _isInitializing = false;
      });
      debugPrint('[ConsultationScreen] Initialization complete!');
    } catch (e, stackTrace) {
      _initTimeout?.cancel();
      setState(() {
        _isInitializing = false;
        _initError = 'Gagal menginisialisasi: ${e.toString().replaceAll('Exception: ', '')}';
      });
      debugPrint('[ConsultationScreen] ERROR during initialization: $e');
      debugPrint('[ConsultationScreen] Stack trace: $stackTrace');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsultasi Kesehatan'),
        elevation: 1,
      ),
      body: _isInitializing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Menghubungkan ke server...'),
                  SizedBox(height: 8),
                  Text(
                    'Mohon tunggu sebentar',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            )
          : _initError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Koneksi Gagal',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _initError!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _initializeConsultation,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Kembali'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Connection status banner (shown when disconnected)
                    Consumer<ConsultationProvider>(
                      builder: (context, provider, child) {
                        // Show error snackbar when error occurs
                        if (provider.errorMessage != null && 
                            provider.errorMessage != _lastErrorMessage) {
                          _lastErrorMessage = provider.errorMessage;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        provider.errorMessage!,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.red.shade700,
                                duration: const Duration(seconds: 5),
                                behavior: SnackBarBehavior.floating,
                                action: SnackBarAction(
                                  label: 'OK',
                                  textColor: Colors.white,
                                  onPressed: () {
                                    provider.clearError();
                                  },
                                ),
                              ),
                            );
                          });
                        }
                        
                        if (!provider.isConnected) {
                          return const ConnectionStatusBanner();
                        }
                        return const SizedBox.shrink();
                      },
                    ),

                    // Message list
                    const Expanded(
                      child: ConsultationMessageList(),
                    ),

                    // Input field
                    const ConsultationInput(),
                  ],
                ),
    );
  }
}
