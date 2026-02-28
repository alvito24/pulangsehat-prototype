import 'package:flutter/material.dart';
import '../../services/activity_task_service.dart';
import '../../core/theme.dart';

class CreateActivityTaskScreen extends StatefulWidget {
  const CreateActivityTaskScreen({super.key});

  @override
  State<CreateActivityTaskScreen> createState() => _CreateActivityTaskScreenState();
}

class _CreateActivityTaskScreenState extends State<CreateActivityTaskScreen> {
  final ActivityTaskService _taskService = ActivityTaskService();
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  
  String _activityType = 'exercise';
  String _frequency = 'daily';
  List<int> _selectedDays = [1, 2, 3, 4, 5, 6, 7]; // All days by default
  TimeOfDay? _reminderTime;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _selectReminderTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    
    if (time != null) {
      setState(() {
        _reminderTime = time;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final targetValue = _targetController.text.trim().isEmpty
          ? null
          : double.tryParse(_targetController.text.trim());
      
      final unit = _unitController.text.trim().isEmpty
          ? null
          : _unitController.text.trim();

      await _taskService.createTask({
        'title': _titleController.text.trim(),
        'activityType': _activityType,
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'targetValue': targetValue,
        'targetUnit': unit,
        'frequency': _frequency,
        'scheduledDays': _selectedDays,
        'reminderTime': _reminderTime != null
            ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}'
            : null,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas berhasil dibuat')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat tugas: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Tugas Baru'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul Tugas *',
                hintText: 'Contoh: Jalan pagi 30 menit',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Judul tugas harus diisi';
                }
                return null;
              },
              maxLength: 100,
            ),
            const SizedBox(height: 16),
            
            // Activity Type
            DropdownButtonFormField<String>(
              value: _activityType,
              decoration: const InputDecoration(
                labelText: 'Jenis Aktivitas *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'exercise', child: Text('Olahraga')),
                DropdownMenuItem(value: 'diet', child: Text('Diet')),
                DropdownMenuItem(value: 'reading', child: Text('Membaca')),
                DropdownMenuItem(value: 'wellness', child: Text('Wellness')),
                DropdownMenuItem(value: 'medication', child: Text('Obat')),
              ],
              onChanged: (value) {
                setState(() {
                  _activityType = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            
            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (Opsional)',
                hintText: 'Tambahkan detail tentang tugas ini',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              maxLength: 200,
            ),
            const SizedBox(height: 16),
            
            // Target Value and Unit
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _targetController,
                    decoration: const InputDecoration(
                      labelText: 'Target (Opsional)',
                      hintText: '30',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unitController,
                    decoration: const InputDecoration(
                      labelText: 'Satuan',
                      hintText: 'menit',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Frequency
            DropdownButtonFormField<String>(
              value: _frequency,
              decoration: const InputDecoration(
                labelText: 'Frekuensi *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'daily', child: Text('Setiap Hari')),
                DropdownMenuItem(value: 'weekly', child: Text('Mingguan')),
                DropdownMenuItem(value: 'custom', child: Text('Kustom')),
              ],
              onChanged: (value) {
                setState(() {
                  _frequency = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            
            // Days selection (if custom frequency)
            if (_frequency == 'custom') ...[
              const Text(
                'Pilih Hari',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _buildDayChip('Sen', 1),
                  _buildDayChip('Sel', 2),
                  _buildDayChip('Rab', 3),
                  _buildDayChip('Kam', 4),
                  _buildDayChip('Jum', 5),
                  _buildDayChip('Sab', 6),
                  _buildDayChip('Min', 7),
                ],
              ),
              const SizedBox(height: 16),
            ],
            
            // Reminder Time
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Waktu Pengingat (Opsional)'),
              subtitle: Text(
                _reminderTime != null
                    ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}'
                    : 'Tidak ada pengingat',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.access_time),
                onPressed: _selectReminderTime,
              ),
            ),
            const SizedBox(height: 24),
            
            // Submit Button
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Buat Tugas',
                      style: TextStyle(fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayChip(String label, int day) {
    final isSelected = _selectedDays.contains(day);
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _selectedDays.add(day);
          } else {
            _selectedDays.remove(day);
          }
        });
      },
      selectedColor: AppColors.primary.withOpacity(0.2),
      checkmarkColor: AppColors.primary,
    );
  }
}
