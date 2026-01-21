import 'package:flutter/material.dart';
import '../../core/theme.dart';

class PdfPreviewScreen extends StatelessWidget {
  const PdfPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview Laporan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _showShareOptions(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PulangSehat',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Laporan Kepatuhan Obat',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                
                // Patient Info
                _buildSectionTitle(context, 'Informasi Pasien'),
                const SizedBox(height: 12),
                _buildInfoRow('Nama', 'Bapak Ahmad'),
                _buildInfoRow('Periode', 'Januari 2026'),
                _buildInfoRow('Tanggal Cetak', '22 Januari 2026'),
                const SizedBox(height: 24),
                
                // Adherence Score
                _buildSectionTitle(context, 'Tingkat Kepatuhan'),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.successLight,
                      border: Border.all(color: AppColors.success, width: 8),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '95%',
                            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Sangat Baik',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Medication List
                _buildSectionTitle(context, 'Daftar Obat'),
                const SizedBox(height: 12),
                _buildMedicationRow(context, 'Paracetamol', '500mg', '3x sehari', 98),
                _buildMedicationRow(context, 'Amoxicillin', '250mg', '2x sehari', 92),
                _buildMedicationRow(context, 'Vitamin C', '1000mg', '1x sehari', 95),
                const SizedBox(height: 24),
                
                // Symptom Notes
                _buildSectionTitle(context, 'Catatan Gejala'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSymptomNote('5 Jan', 'Pusing ringan setelah minum obat'),
                      const SizedBox(height: 8),
                      _buildSymptomNote('12 Jan', 'Mual di pagi hari'),
                      const SizedBox(height: 8),
                      _buildSymptomNote('18 Jan', 'Kondisi membaik'),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                
                // Share Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showSnackbar(context, 'Mengirim ke WhatsApp...'),
                        icon: const Icon(Icons.message_rounded),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showSnackbar(context, 'Mengirim ke Email...'),
                        icon: const Icon(Icons.email_outlined),
                        label: const Text('Email'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: AppColors.darkAccent,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildMedicationRow(BuildContext context, String name, String dose, String frequency, int adherence) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text('$dose • $frequency', 
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: adherence >= 90 ? AppColors.successLight : AppColors.warningLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$adherence%',
              style: TextStyle(
                color: adherence >= 90 ? AppColors.success : AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomNote(String date, String note) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          date,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(note, style: const TextStyle(color: AppColors.textSecondary)),
        ),
      ],
    );
  }

  void _showShareOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bagikan Laporan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.message_rounded, color: AppColors.success),
              ),
              title: const Text('WhatsApp'),
              subtitle: const Text('Kirim ke kontak'),
              onTap: () {
                Navigator.pop(context);
                _showSnackbar(context, 'Mengirim ke WhatsApp...');
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.email_outlined, color: AppColors.primary),
              ),
              title: const Text('Email'),
              subtitle: const Text('Kirim ke dokter'),
              onTap: () {
                Navigator.pop(context);
                _showSnackbar(context, 'Mengirim ke Email...');
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
