import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/config/env_config.dart';
import '../../services/medication_service.dart';
import '../../models/medication_model.dart';
import '../../utils/auth_utils.dart';

class ScanResultScreen extends StatefulWidget {
  const ScanResultScreen({super.key});

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  late List<ScanMedicationItem> _medications;
  late String _imageUrl;
  late String _patientProfileId;
  Map<String, dynamic>? _ocrRawData;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rawArgs = ModalRoute.of(context)!.settings.arguments as Map;
    final args = rawArgs.map((key, value) => MapEntry(key.toString(), value));
    // Handle both single object (legacy) and new array structure
    if (args.containsKey('medications') && args['medications'] is List) {
      _medications = List<ScanMedicationItem>.from(args['medications']);
    } else {
      // Should not happen with new strict types but keeping safety
      _medications = [];
    }

    _imageUrl = args['imageUrl'] ?? '';
    _patientProfileId = args['patientProfileId'] ?? '';
    _ocrRawData = args['ocrRawData'];
  }

  void _navigateBackToHome() {
    if (!mounted) return;
    final isCaregiver = AuthUtils.isCaregiver(context);
    final String route = isCaregiver ? '/caregiver-home' : '/patient-home';

    // print("ScanResultScreen: Navigating back to $route");
    Navigator.pushNamedAndRemoveUntil(context, route, (route) => false);
  }

  void _validateItem(int index, ScanMedicationItem item) async {
    // Navigate to Validation Screen for a single item
    // We wait for the result to know if it was saved
    final result = await Navigator.pushNamed(
      context,
      '/validation',
      arguments: {
        'name': item.name,
        'dosage': item.dosage,
        'instructions': item.instructions,
        'frequency': item.frequency,
        'timing': item.timing,
        'imageUrl': _imageUrl,
        'patientProfileId': _patientProfileId,
        'ocrRawData': _ocrRawData,
        // Pass enhanced MCP recommendations
        'recommendedTimeWindows': item.recommendedTimeWindows,
        'recommendedStartDate': item.recommendedStartDate,
        'recommendedEndDate': item.recommendedEndDate,
        'recommendedReminderInterval': item.recommendedReminderInterval,
      },
    );

    if (result == true) {
      // Item saved successfully, remove from list
      setState(() {
        _medications.removeAt(index);
      });

      if (_medications.isEmpty) {
        // All done, go home
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua obat berhasil disimpan!')),
        );
        _navigateBackToHome();
      }
    }
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: Image.network(imageUrl, fit: BoxFit.contain),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveRemainingItems() async {
    if (_medications.isEmpty) {
      _navigateBackToHome();
      return;
    }

    setState(() {
      // Show loading indicator or block UI somehow?
      // For now we just show a snackbar or similar, wait, button has no loading state.
      // Ideally should show a dialog or set a state.
    });

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final medicationService = MedicationService(); // Or inject

      // Prepare bulk data
      final List<Map<String, dynamic>> medsToCreate = [];

      for (var item in _medications) {
        // Default values if OCR missed them
        String name = item.name.isNotEmpty ? item.name : 'Obat Tanpa Nama';
        String dosage = item.dosage.isNotEmpty
            ? item.dosage
            : 'Sesuai instruksi';

        // Determine frequency and create appropriate schedules
        String frequency = 'once_daily';
        List<Map<String, dynamic>> schedules = [];

        // Parse frequency from item if available
        if (item.frequency != null && item.frequency!.isNotEmpty) {
          String freq = item.frequency!.toLowerCase();
          if (freq.contains('3') ||
              freq.contains('tiga') ||
              freq.contains('three')) {
            frequency = 'three_times_daily';
          } else if (freq.contains('2') ||
              freq.contains('dua') ||
              freq.contains('two') ||
              freq.contains('twice')) {
            frequency = 'twice_daily';
          }
        }

        // Create schedules based on frequency
        if (frequency == 'three_times_daily') {
          schedules = [
            {
              'timeOfDay': '08:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
            {
              'timeOfDay': '13:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
            {
              'timeOfDay': '19:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
          ];
        } else if (frequency == 'twice_daily') {
          schedules = [
            {
              'timeOfDay': '08:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
            {
              'timeOfDay': '20:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
          ];
        } else {
          // once_daily
          schedules = [
            {
              'timeOfDay': '08:00',
              'timingRelation': 'after_meal',
              'frequency': frequency,
            },
          ];
        }

        medsToCreate.add({
          'patientProfileId': _patientProfileId,
          'name': name,
          'dosage': dosage,
          'instructions': item.instructions,
          'imageUrl': _imageUrl,
          'ocrRawData': _ocrRawData ?? {},
          'schedules': schedules,
        });
      }

      await medicationService.createMedicationsBulk({
        'patientProfileId': _patientProfileId,
        'medications': medsToCreate,
      });

      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading dialog
      _navigateBackToHome();
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Dismiss loading dialog
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan sisa obat: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Scan'), elevation: 0),
      body: Column(
        children: [
          // Image Header
          GestureDetector(
            onTap: () =>
                _showFullImage(context, '${EnvConfig.baseUrl}$_imageUrl'),
            child: Container(
              height: 200,
              width: double.infinity,
              color: Colors.grey[100],
              child: Image.network(
                '${EnvConfig.baseUrl}$_imageUrl',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Ditemukan ${_medications.length} obat',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),

          Expanded(
            child: _medications.isEmpty
                ? const Center(child: Text("Semua obat telah diperiksa"))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _medications.length,
                    itemBuilder: (context, index) {
                      final item = _medications[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12),
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.1,
                            ),
                            child: const Icon(
                              Icons.medication,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            item.name.isNotEmpty
                                ? item.name
                                : 'Obat Tanpa Nama',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('${item.dosage} • ${item.frequency ?? '-'}'),
                              if (item.confidence > 0)
                                Text(
                                  'Akurasi: ${(item.confidence * 100).toInt()}%',
                                  style: TextStyle(
                                    color: (item.confidence > 0.8)
                                        ? Colors.green
                                        : Colors.orange,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () => _validateItem(index, item),
                        ),
                      );
                    },
                  ),
          ),

          // "Done" button if list is empty (or they want to skip rest)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: _saveRemainingItems,
                  child: Text(
                    _medications.isEmpty
                        ? 'Selesai'
                        : 'Simpan Semua Sisanya (Lewati Edit)',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
