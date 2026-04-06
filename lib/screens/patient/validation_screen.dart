import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/config/env_config.dart';
import '../../services/medication_service.dart';
import '../../models/medication_model.dart';
import '../../utils/snackbar_utils.dart';

class ValidationScreen extends StatefulWidget {
  const ValidationScreen({super.key});

  @override
  State<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends State<ValidationScreen> {
  final _formKey = GlobalKey<FormState>();
  final MedicationService _medicationService = MedicationService();

  late String _patientProfileId;
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late String _imageUrl;
  late TextEditingController _instructionsController;

  DateTime _startDate = DateTime.now();
  DateTime? _endDate; // Null means ongoing

  Map<String, dynamic>? _ocrData;
  bool _isSaving = false;

  // List of schedules instead of single time/frequency
  // Each item: { 'start': TimeOfDay, 'end': TimeOfDay, 'relation': String }
  final List<Map<String, dynamic>> _schedules = [];

  final Map<String, String> _timingRelations = {
    'before_meal': 'Sebelum Makan',
    'after_meal': 'Sesudah Makan',
    'with_meal': 'Bersama Makan',
    'anytime': 'Kapan Saja',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ocrData == null) {
      final rawArgs = ModalRoute.of(context)!.settings.arguments as Map;
      final args = rawArgs.map((key, value) => MapEntry(key.toString(), value));
      _ocrData = args;
      _patientProfileId = args['patientProfileId'] ?? '';
      _imageUrl = args['imageUrl'] ?? '';

      _nameController = TextEditingController(text: args['name'] ?? '');
      _dosageController = TextEditingController(text: args['dosage'] ?? '');
      _instructionsController = TextEditingController(
        text: args['instructions'] ?? '',
      );

      // Initialize Dates from Recommendations
      if (args['recommendedStartDate'] != null) {
        try {
          _startDate = DateTime.parse(args['recommendedStartDate']);
        } catch (_) {}
      }
      if (args['recommendedEndDate'] != null) {
        try {
          _endDate = DateTime.parse(args['recommendedEndDate']);
        } catch (_) {}
      }

      // Initialize Schedules from Recommendations
      if (args['recommendedTimeWindows'] != null &&
          (args['recommendedTimeWindows'] as List).isNotEmpty) {
        final recs =
            args['recommendedTimeWindows'] as List<TimeWindowRecommendation>;
        final int interval = args['recommendedReminderInterval'] ?? 0;

        for (var rec in recs) {
          try {
            final startParts = rec.timeWindowStart
                .split(':')
                .map(int.parse)
                .toList();
            final endParts = rec.timeWindowEnd
                .split(':')
                .map(int.parse)
                .toList();

            _schedules.add({
              'start': TimeOfDay(hour: startParts[0], minute: startParts[1]),
              'end': TimeOfDay(hour: endParts[0], minute: endParts[1]),
              'relation': rec.timingRelation,
              'reminderInterval': interval,
            });
          } catch (e) {
            // print("Error parsing schedule recommendation: $e");
          }
        }
      }

      // Add a default schedule if none exists
      if (_schedules.isEmpty) {
        _schedules.add({
          'start': const TimeOfDay(hour: 8, minute: 0),
          'end': const TimeOfDay(hour: 10, minute: 0),
          'relation': 'after_meal',
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)), // 2 years
      initialDateRange: _endDate != null
          ? DateTimeRange(start: _startDate, end: _endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Future<void> _showScheduleDialog({int? index}) async {
    // Initial values
    TimeOfDay start = const TimeOfDay(hour: 8, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 12, minute: 0);
    String relation = 'after_meal';
    int reminderInterval = 0;

    // Like "Edit" mode if index is passed
    if (index != null) {
      final s = _schedules[index];
      start = s['start'];
      end = s['end'];
      relation = s['relation'];
      reminderInterval = s['reminderInterval'] ?? 0;
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Text(index == null ? 'Tambah Jadwal' : 'Edit Jadwal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTimePickerRow(
                  context,
                  "Mulai",
                  start,
                  (t) => setStateDialog(() => start = t),
                ),
                const SizedBox(height: 12),
                _buildTimePickerRow(
                  context,
                  "Selesai",
                  end,
                  (t) => setStateDialog(() => end = t),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: relation,
                  decoration: const InputDecoration(
                    labelText: 'Waktu Makan',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: _timingRelations.entries.map((e) {
                    return DropdownMenuItem(value: e.key, child: Text(e.value));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => relation = val);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: reminderInterval,
                  decoration: const InputDecoration(
                    labelText: 'Ingatkan Setiap (Menit)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    prefixIcon: Icon(Icons.alarm),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text("Tidak Ada")),
                    DropdownMenuItem(value: 5, child: Text("5 Menit")),
                    DropdownMenuItem(value: 10, child: Text("10 Menit")),
                    DropdownMenuItem(value: 15, child: Text("15 Menit")),
                    DropdownMenuItem(value: 30, child: Text("30 Menit")),
                    DropdownMenuItem(value: 60, child: Text("1 Jam")),
                  ],
                  onChanged: (val) {
                    if (val != null)
                      setStateDialog(() => reminderInterval = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  final newItem = {
                    'start': start,
                    'end': end,
                    'relation': relation,
                    'reminderInterval': reminderInterval,
                  };

                  if (index != null) {
                    _schedules[index] = newItem;
                  } else {
                    _schedules.add(newItem);
                  }
                });
                Navigator.pop(ctx);
              },
              child: Text(index == null ? 'Tambah' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePickerRow(
    BuildContext context,
    String label,
    TimeOfDay time,
    Function(TimeOfDay) onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        TextButton(
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: time,
            );
            if (picked != null) onChanged(picked);
          },
          child: Text(
            time.format(context),
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  void _removeSchedule(int index) {
    setState(() {
      _schedules.removeAt(index);
    });
  }

  Future<void> _saveMedication() async {
    if (!_formKey.currentState!.validate()) return;
    if (_schedules.isEmpty) {
      SnackBarUtils.showWarning(context, 'Minimal harus ada 1 jadwal');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Determine frequency string based on count
      String frequency = 'custom';
      if (_schedules.length == 1) {
        frequency = 'once_daily';
      } else if (_schedules.length == 2) {
        frequency = 'twice_daily';
      } else if (_schedules.length == 3) {
        frequency = 'three_times_daily';
      }

      final List<Map<String, dynamic>> schedulesPayload = _schedules.map((s) {
        final start = s['start'] as TimeOfDay;
        final end = s['end'] as TimeOfDay;

        return {
          'timeOfDay':
              '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}', // Start time as primary time
          'timeWindowStart':
              '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
          'timeWindowEnd':
              '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}',
          'timingRelation': s['relation'],
          'frequency': frequency,
          'reminderInterval': s['reminderInterval'] ?? 0,
        };
      }).toList();

      // Sanitize ocrRawData for JSON serialization
      // Convert custom objects (TimeWindowRecommendation) to Maps
      final cleanOcrData = Map<String, dynamic>.from(_ocrData!);
      if (cleanOcrData['recommendedTimeWindows'] is List) {
        cleanOcrData['recommendedTimeWindows'] =
            (cleanOcrData['recommendedTimeWindows'] as List)
                .map((e) => e is TimeWindowRecommendation ? e.toJson() : e)
                .toList();
      }

      final medicationData = {
        'patientProfileId': _patientProfileId,
        'name': _nameController.text,
        'dosage': _dosageController.text,
        'instructions': _instructionsController.text,
        'imageUrl': _imageUrl,
        'ocrRawData': cleanOcrData,
        'startDate': _startDate.toIso8601String(),
        'endDate': _endDate?.toIso8601String(),
        'schedules': schedulesPayload,
      };

      await _medicationService.createMedication(medicationData);

      if (!mounted) return;

      SnackBarUtils.showSuccess(context, 'Jadwal minum obat berhasil dibuat');

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(context, 'Gagal menyimpan: $e');
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ocrData == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Data Obat'), elevation: 0),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Image Preview
            GestureDetector(
              onTap: () =>
                  _showFullImage(context, '${EnvConfig.baseUrl}$_imageUrl'),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  '${EnvConfig.baseUrl}$_imageUrl',
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 180,
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 40,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 24),

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Obat',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.medication),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Nama obat wajib diisi'
                  : null,
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _dosageController,
              decoration: const InputDecoration(
                labelText: 'Dosis (cth: 1 tablet / 10mg)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.scale),
              ),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _instructionsController,
              decoration: const InputDecoration(
                labelText: 'Instruksi Tambahan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
                hintText: 'Cth: Gerus halus, kocok dahulu',
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 16),

            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey[400]!),
              ),
              child: ListTile(
                leading: const Icon(Icons.date_range, color: AppColors.primary),
                title: const Text("Periode Minum Obat"),
                subtitle: Text(
                  "${_formatDate(_startDate)} - ${_endDate != null ? _formatDate(_endDate!) : 'Terus Menerus'}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: const Icon(Icons.edit, size: 16),
                onTap: _selectDateRange,
              ),
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Jadwal Konsumsi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => _showScheduleDialog(),
                  icon: const Icon(Icons.add),
                  label: const Text("Tambah"),
                ),
              ],
            ),

            if (_schedules.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    "Belum ada jadwal. Tekan Tambah.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _schedules.length,
                itemBuilder: (ctx, i) {
                  final s = _schedules[i];
                  final TimeOfDay start = s['start'];
                  final TimeOfDay end = s['end'];
                  final String relationLabel =
                      _timingRelations[s['relation']] ?? s['relation'];

                  return Card(
                    elevation: 0,
                    color: Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey[300]!),
                    ),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => _showScheduleDialog(index: i),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          start.format(context),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      title: Text("Sampai ${end.format(context)}"),
                      subtitle: Text(relationLabel),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _removeSchedule(i),
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 32),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveMedication,
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Simpan Semua'),
              ),
            ),
          ],
        ),
      ),
    );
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

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}
