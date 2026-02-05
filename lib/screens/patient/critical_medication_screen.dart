import 'package:flutter/material.dart';
import '../../models/dashboard_model.dart'; // Reuse ScheduleItem
import '../../core/theme.dart';
import '../../services/medication_service.dart';
import '../../core/config/env_config.dart';

class CriticalMedicationScreen extends StatefulWidget {
  final ScheduleItem schedule;

  const CriticalMedicationScreen({super.key, required this.schedule});

  @override
  State<CriticalMedicationScreen> createState() => _CriticalMedicationScreenState();
}

class _CriticalMedicationScreenState extends State<CriticalMedicationScreen> {
  final MedicationService _medicationService = MedicationService();
  bool _isLoading = false;

  Future<void> _handleAction(String status) async {
    setState(() => _isLoading = true);
    try {
      await _medicationService.updateScheduleStatus(
        widget.schedule.id, 
        status, 
        status == 'skipped' ? 'Skipped from critical alert' : null
      );
      
      if (mounted) {
        // Can jump back to home/dashboard
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // PopScope prevents back button
    return PopScope(
      canPop: false, 
      child: Scaffold(
        backgroundColor: Colors.red[50],
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.warning_amber_rounded, size: 80, color: Colors.red),
                const SizedBox(height: 24),
                
                const Text(
                  "PENTING!",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.red),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Waktunya minum obat sekarang.\nAplikasi terkunci sampai Anda merespon.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
                
                const SizedBox(height: 48),
                
                // Medication Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        if (widget.schedule.imageUrl.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              "${EnvConfig.baseUrl}${widget.schedule.imageUrl}",
                              height: 100, width: 100, fit: BoxFit.cover,
                              errorBuilder: (_,__,___) => const Icon(Icons.medication, size: 80, color: AppColors.primary),
                            ),
                          )
                        else
                           const Icon(Icons.medication, size: 80, color: AppColors.primary),
                        
                        const SizedBox(height: 16),
                        Text(
                          widget.schedule.medicationName,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          widget.schedule.dosage,
                          style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(20)),
                          child: Text(widget.schedule.timeOfDay, style: TextStyle(color: Colors.red[800], fontWeight: FontWeight.bold)),
                        )
                      ],
                    ),
                  ),
                ),
                
                const Spacer(),
                
                if (_isLoading)
                  const CircularProgressIndicator()
                else 
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: () => _handleAction('completed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text("SAYA SUDAH MINUM", style: TextStyle(fontSize: 18, color: Colors.white)),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => _handleAction('skipped'),
                        style: TextButton.styleFrom(foregroundColor: Colors.grey),
                        child: const Text("LEWATI (Saya tidak bisa minum)"),
                      ),
                    ],
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
