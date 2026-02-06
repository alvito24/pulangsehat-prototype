import 'package:flutter/material.dart';
import '../../models/medication_model.dart';
import '../../services/medication_service.dart';
import '../../core/theme.dart';
import '../../core/config/env_config.dart';
import 'edit_medication_screen.dart';

class MedicationDetailScreen extends StatefulWidget {
  final MedicationModel medication;

  const MedicationDetailScreen({super.key, required this.medication});

  @override
  State<MedicationDetailScreen> createState() => _MedicationDetailScreenState();
}

class _MedicationDetailScreenState extends State<MedicationDetailScreen> {
  final MedicationService _service = MedicationService();
  late MedicationModel _medication;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _medication = widget.medication;
  }

  Future<void> _deleteMedication() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Obat?'),
        content: const Text('Tindakan ini tidak dapat dibatalkan. Jadwal terkait juga akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      await _service.deleteMedication(_medication.id);
      if (!mounted) return;
      Navigator.pop(context, true); // Return true to trigger refresh
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  Future<void> _navigateToEdit() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditMedicationScreen(medication: _medication),
      ),
    );

    if (result == true) {
      // Refresh data
       // Since the API returns the updated model in EditScreen, we could pass it back.
       // But for now, let's just pop with result=true to refresh dashboard, 
       // OR we can fetch fresh data here. 
       // Let's implement fetch here if we want to stay on this screen.
       // But usually typically we might just go back or refresh.
       // To be simple: Let's pop back to dashboard to refresh everything.
       if (!mounted) return;
       Navigator.pop(context, true);
    }
  }

  Future<void> _showEditScheduleDialog(ScheduleModel schedule) async {
    TimeOfDay? startTime = _parseTimeOfDay(schedule.timeWindowStart);
    TimeOfDay? endTime = _parseTimeOfDay(schedule.timeWindowEnd);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _EditScheduleDialog(
        medicationName: _medication.name,
        initialStartTime: startTime ?? TimeOfDay(hour: 8, minute: 0),
        initialEndTime: endTime ?? TimeOfDay(hour: 9, minute: 0),
      ),
    );

    if (result != null && mounted) {
      await _updateSchedule(schedule.id, result);
    }
  }

  TimeOfDay? _parseTimeOfDay(String time) {
    try {
      final parts = time.split(':');
      if (parts.length == 2) {
        return TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (e) {
      // Invalid time format
    }
    return null;
  }

  Future<void> _updateSchedule(String scheduleId, Map<String, String> data) async {
    setState(() => _isLoading = true);
    
    try {
      await _service.updateSchedule(scheduleId, data);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jadwal berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Pop back to refresh the list
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui jadwal: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_medication.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _navigateToEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.redAccent),
            onPressed: _deleteMedication,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_medication.imageUrl != null && _medication.imageUrl!.isNotEmpty)
              Container(
                height: 250,
                width: double.infinity,
                color: Colors.grey[200],
                child: Image.network(
                  "${EnvConfig.baseUrl}${_medication.imageUrl}",
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.medication, size: 64, color: Colors.grey),
                  ),
                ),
              )
            else
              Container(
                height: 150,
                color: AppColors.primary.withOpacity(0.1),
                child: const Center(
                  child: Icon(Icons.medication, size: 64, color: AppColors.primary),
                ),
              ),
            
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Dosis', _medication.dosage),
                  const Divider(),
                  _buildInfoRow('Instruksi', _medication.instructions ?? '-'),
                  const Divider(),
                  _buildInfoRow('Frekuensi', _medication.schedules.isNotEmpty 
                      ? _medication.schedules.first.frequency 
                      : '-'),
                  const SizedBox(height: 24),
                  const Text(
                    'Jadwal',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_medication.schedules.isEmpty)
                     const Text('Tidak ada jadwal aktif.')
                  else
                    ..._medication.schedules.map((s) {
                       String timeDisplay = s.timeOfDay;
                       if (s.timeWindowStart.isNotEmpty && s.timeWindowEnd.isNotEmpty) {
                          timeDisplay = "${s.timeWindowStart} - ${s.timeWindowEnd}";
                       }
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.access_time),
                          title: Text(timeDisplay),
                          subtitle: Text(s.timingRelation),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () => _showEditScheduleDialog(s),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}


class _EditScheduleDialog extends StatefulWidget {
  final String medicationName;
  final TimeOfDay initialStartTime;
  final TimeOfDay initialEndTime;

  const _EditScheduleDialog({
    required this.medicationName,
    required this.initialStartTime,
    required this.initialEndTime,
  });

  @override
  State<_EditScheduleDialog> createState() => _EditScheduleDialogState();
}

class _EditScheduleDialogState extends State<_EditScheduleDialog> {
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  @override
  void initState() {
    super.initState();
    _startTime = widget.initialStartTime;
    _endTime = widget.initialEndTime;
  }

  String _formatTimeOfDay(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _selectStartTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit Jadwal\n${widget.medicationName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Waktu Mulai'),
            subtitle: Text(_formatTimeOfDay(_startTime)),
            onTap: _selectStartTime,
            trailing: const Icon(Icons.edit),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Waktu Selesai'),
            subtitle: Text(_formatTimeOfDay(_endTime)),
            onTap: _selectEndTime,
            trailing: const Icon(Icons.edit),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'timeWindowStart': _formatTimeOfDay(_startTime),
              'timeWindowEnd': _formatTimeOfDay(_endTime),
            });
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
