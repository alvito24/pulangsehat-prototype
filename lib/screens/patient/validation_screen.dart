import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/app_state.dart';

class ValidationScreen extends StatefulWidget {
  const ValidationScreen({super.key});

  @override
  State<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends State<ValidationScreen> {
  final _nameController = TextEditingController(text: 'Paracetamol');
  final _doseController = TextEditingController(text: '500mg');
  final _frequencyController = TextEditingController(text: '3x sehari');
  final _instructionsController = TextEditingController(text: 'Sesudah makan');

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    _frequencyController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  void _handleConfirm() {
    final appState = Provider.of<AppState>(context, listen: false);
    appState.addMockMedication();
    
    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.white),
            SizedBox(width: 12),
            Text('Jadwal obat berhasil disimpan'),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    
    Navigator.pushNamedAndRemoveUntil(
      context, 
      '/patient-home', 
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Validasi Resep'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Success Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.successMedium),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'AI berhasil membaca resep. Periksa dan konfirmasi data di bawah.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Form Fields
            Text(
              'Nama Obat',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.medication_outlined),
              ),
            ),
            const SizedBox(height: 20),
            
            Text(
              'Dosis',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _doseController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.scale_outlined),
              ),
            ),
            const SizedBox(height: 20),
            
            Text(
              'Frekuensi',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _frequencyController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.repeat_rounded),
              ),
            ),
            const SizedBox(height: 20),
            
            Text(
              'Waktu Minum',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _instructionsController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.access_time_rounded),
              ),
            ),
            const SizedBox(height: 32),
            
            // Confirm Button
            SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _handleConfirm,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Konfirmasi & Simpan'),
              ),
            ),
            const SizedBox(height: 12),
            
            // Rescan Button
            SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pushReplacementNamed(context, '/camera-scan'),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Scan Ulang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
