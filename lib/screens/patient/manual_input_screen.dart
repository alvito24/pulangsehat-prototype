import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../services/medication_service.dart';
import '../../services/user_service.dart';

class ManualInputScreen extends StatefulWidget {
  final String? patientProfileId;

  const ManualInputScreen({super.key, this.patientProfileId});

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  final _formKey = GlobalKey<FormState>();
  final MedicationService _medicationService = MedicationService();
  final UserService _userService = UserService();

  // Form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();

  // Form state
  String _selectedUnit = 'mg';
  int _selectedFrequency = 3;
  String? _customFrequency;
  String _selectedMealRelation = 'after';
  List<TimeOfDay> _scheduleTimes = [];
  
  // Multiple medications support
  List<Map<String, dynamic>> _medications = [];
  int _currentMedicationIndex = 0;
  
  // Patient info
  String? _patientName;
  bool _isLoading = false;
  bool _isFetchingPatient = true;

  final List<String> _units = ['mg', 'ml', 'tablet', 'kapsul', 'sendok teh'];
  final List<int> _frequencies = [1, 2, 3, 4];
  final Map<String, String> _mealRelations = {
    'after': 'Sesudah Makan',
    'before': 'Sebelum Makan',
    'anytime': 'Bebas',
  };

  @override
  void initState() {
    super.initState();
    _fetchPatientInfo();
    _generateDefaultSchedules();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _fetchPatientInfo() async {
    try {
      final patients = await _userService.getCaregiverPatients();
      final patient = patients.firstWhere(
        (p) => p['patientProfileId'] == widget.patientProfileId,
        orElse: () => {'name': 'Pasien'},
      );
      
      if (mounted) {
        setState(() {
          _patientName = patient['name'] as String?;
          _isFetchingPatient = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _patientName = 'Pasien';
          _isFetchingPatient = false;
        });
      }
    }
  }

  void _generateDefaultSchedules() {
    _scheduleTimes.clear();
    
    if (_selectedFrequency == 1) {
      _scheduleTimes.add(const TimeOfDay(hour: 8, minute: 0));
    } else if (_selectedFrequency == 2) {
      _scheduleTimes.addAll([
        const TimeOfDay(hour: 8, minute: 0),
        const TimeOfDay(hour: 20, minute: 0),
      ]);
    } else if (_selectedFrequency == 3) {
      _scheduleTimes.addAll([
        const TimeOfDay(hour: 7, minute: 0),
        const TimeOfDay(hour: 13, minute: 0),
        const TimeOfDay(hour: 19, minute: 0),
      ]);
    } else if (_selectedFrequency == 4) {
      _scheduleTimes.addAll([
        const TimeOfDay(hour: 7, minute: 0),
        const TimeOfDay(hour: 12, minute: 0),
        const TimeOfDay(hour: 17, minute: 0),
        const TimeOfDay(hour: 22, minute: 0),
      ]);
    } else {
      // For custom frequency (5-12x), distribute evenly across 24 hours
      final interval = 24 ~/ _selectedFrequency;
      int startHour = 7; // Start at 7 AM
      
      for (int i = 0; i < _selectedFrequency; i++) {
        final hour = (startHour + (i * interval)) % 24;
        _scheduleTimes.add(TimeOfDay(hour: hour, minute: 0));
      }
    }
  }

  Future<void> _pickTime(int index) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _scheduleTimes[index],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _scheduleTimes[index] = picked;
      });
    }
  }

  void _showCustomFrequencyDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Frekuensi Kustom'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Berapa kali sehari?',
            hintText: 'Misal: 5',
            helperText: 'Maksimal 12x sehari',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 0 && value <= 12) {
                setState(() {
                  _selectedFrequency = value;
                  _customFrequency = '${value}x Sehari';
                  _generateDefaultSchedules();
                });
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Masukkan angka 1-12')),
                );
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _addAnotherMedication() {
    // Validate current form first
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_scheduleTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih waktu minum obat')),
      );
      return;
    }

    // Save current medication data
    final currentMedication = {
      'name': _nameController.text.trim(),
      'dosage': '${_dosageController.text} $_selectedUnit',
      'unit': _selectedUnit,
      'frequency': _selectedFrequency,
      'customFrequency': _customFrequency,
      'mealRelation': _selectedMealRelation,
      'scheduleTimes': List<TimeOfDay>.from(_scheduleTimes),
      'stock': _stockController.text,
      'instructions': _instructionsController.text.trim(),
    };

    setState(() {
      _medications.add(currentMedication);
      
      // Clear form for next medication
      _nameController.clear();
      _dosageController.clear();
      _stockController.clear();
      _instructionsController.clear();
      _selectedUnit = 'mg';
      _selectedFrequency = 3;
      _customFrequency = null;
      _selectedMealRelation = 'after';
      _generateDefaultSchedules();
      _currentMedicationIndex++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Obat "${currentMedication['name']}" ditambahkan. Total: ${_medications.length + 1} obat'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _removeMedication(int index) {
    setState(() {
      _medications.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Obat dihapus'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _editMedication(int index) {
    final med = _medications[index];
    
    setState(() {
      // Load medication data to form
      _nameController.text = med['name'];
      _dosageController.text = med['dosage'].toString().split(' ')[0]; // Extract number only
      _selectedUnit = med['unit'];
      _selectedFrequency = med['frequency'];
      _customFrequency = med['customFrequency'];
      _selectedMealRelation = med['mealRelation'];
      _scheduleTimes = List<TimeOfDay>.from(med['scheduleTimes']);
      _stockController.text = med['stock'];
      _instructionsController.text = med['instructions'];
      
      // Remove from list (will be re-added when user clicks "Tambah Obat Lain" or saves)
      _medications.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Edit obat. Tekan "Tambah Obat Lain" untuk menyimpan perubahan'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  String _getMealRelationLabel(String mealRelation) {
    switch (mealRelation) {
      case 'before':
        return 'Sebelum Makan';
      case 'after':
        return 'Sesudah Makan';
      case 'anytime':
        return 'Bebas';
      default:
        return 'Bebas';
    }
  }

  Future<void> _saveMedication() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_scheduleTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih waktu minum obat')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Add current form data to medications list
      final currentMedication = {
        'name': _nameController.text.trim(),
        'dosage': '${_dosageController.text} $_selectedUnit',
        'unit': _selectedUnit,
        'frequency': _selectedFrequency,
        'customFrequency': _customFrequency,
        'mealRelation': _selectedMealRelation,
        'scheduleTimes': List<TimeOfDay>.from(_scheduleTimes),
        'stock': _stockController.text,
        'instructions': _instructionsController.text.trim(),
      };

      final allMedications = [..._medications, currentMedication];

      // Build payload for all medications
      final medicationsPayload = allMedications.map((med) {
        // Map meal relation to backend enum
        String timingRelation;
        switch (med['mealRelation']) {
          case 'before':
            timingRelation = 'before_meal';
            break;
          case 'after':
            timingRelation = 'after_meal';
            break;
          case 'anytime':
            timingRelation = 'anytime';
            break;
          default:
            timingRelation = 'anytime';
        }
        
        // Map frequency to backend enum
        String frequencyEnum;
        final freq = med['frequency'] as int;
        if (freq == 1) {
          frequencyEnum = 'once_daily';
        } else if (freq == 2) {
          frequencyEnum = 'twice_daily';
        } else if (freq == 3) {
          frequencyEnum = 'three_times_daily';
        } else {
          frequencyEnum = 'custom';
        }
        
        // Create schedules with proper format
        final schedules = (med['scheduleTimes'] as List<TimeOfDay>).map((time) {
          final timeStr = _formatTime(time);
          return {
            'timeOfDay': timeStr,
            'timeWindowStart': timeStr,
            'timeWindowEnd': timeStr,
            'timingRelation': timingRelation,
            'frequency': frequencyEnum,
          };
        }).toList();

        return {
          'patientProfileId': widget.patientProfileId,
          'name': med['name'],
          'dosage': med['dosage'],
          'instructions': (med['instructions'] as String).isEmpty 
              ? null 
              : med['instructions'],
          'schedules': schedules,
        };
      }).toList();

      final payload = {
        'patientProfileId': widget.patientProfileId,
        'medications': medicationsPayload,
      };

      await _medicationService.createMedicationsBulk(payload);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${allMedications.length} obat berhasil ditambahkan'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Navigate back to dashboard
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Input Manual Obat',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _isFetchingPatient
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Patient context banner
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Text(
                          _patientName?.isNotEmpty == true 
                              ? _patientName![0].toUpperCase() 
                              : 'P',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Menambahkan obat untuk: ${_patientName ?? "Pasien"}',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Form
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        // Show added medications list
                        if (_medications.isNotEmpty) ...[
                          _buildAddedMedicationsList(),
                          const SizedBox(height: 20),
                          const Divider(thickness: 2),
                          const SizedBox(height: 20),
                          Text(
                            'Obat ${_medications.length + 1}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        
                        _buildMedicationNameField(),
                        const SizedBox(height: 20),
                        _buildDosageField(),
                        const SizedBox(height: 20),
                        _buildFrequencySection(),
                        const SizedBox(height: 20),
                        _buildScheduleTimesSection(),
                        const SizedBox(height: 20),
                        _buildMealRelationSection(),
                        const SizedBox(height: 20),
                        _buildStockField(),
                        const SizedBox(height: 20),
                        _buildInstructionsField(),
                        const SizedBox(height: 20),
                        
                        // Add another medication button
                        OutlinedButton.icon(
                          onPressed: _addAnotherMedication,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Obat Lain'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary, width: 2),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 100), // Space for bottom button
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _buildBottomButton(),
    );
  }

  Widget _buildAddedMedicationsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 20),
            const SizedBox(width: 8),
            Text(
              'Obat yang sudah ditambahkan (${_medications.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(_medications.length, (index) {
          final med = _medications[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${index + 1}. ${med['name']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${med['dosage']} • ${med['customFrequency'] ?? '${med['frequency']}x Sehari'}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                      Text(
                        '${_getMealRelationLabel(med['mealRelation'])} • ${(med['scheduleTimes'] as List).length} waktu',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                  onPressed: () => _editMedication(index),
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _removeMedication(index),
                  tooltip: 'Hapus',
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMedicationNameField() {
    return TextFormField(
      controller: _nameController,
      decoration: InputDecoration(
        labelText: 'Nama Obat',
        hintText: 'Misal: Amoxicillin',
        prefixIcon: const Icon(Icons.medication, color: AppColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Nama obat wajib diisi';
        }
        return null;
      },
    );
  }

  Widget _buildDosageField() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: TextFormField(
            controller: _dosageController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Dosis',
              hintText: 'Misal: 500',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Dosis wajib diisi';
              }
              return null;
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: DropdownButtonFormField<String>(
            value: _selectedUnit,
            decoration: InputDecoration(
              labelText: 'Unit',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              isDense: true,
            ),
            items: _units.map((unit) {
              return DropdownMenuItem(
                value: unit, 
                child: Text(unit, style: const TextStyle(fontSize: 14)),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => _selectedUnit = value!);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFrequencySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Frekuensi Minum',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ..._frequencies.map((freq) => _buildFrequencyChip('${freq}x Sehari', freq)),
            _buildFrequencyChip('Lainnya', -1),
          ],
        ),
      ],
    );
  }

  Widget _buildFrequencyChip(String label, int frequency) {
    final isSelected = frequency == -1 
        ? _customFrequency != null 
        : _selectedFrequency == frequency && _customFrequency == null;

    return ChoiceChip(
      label: Text(_customFrequency != null && frequency == -1 ? _customFrequency! : label),
      selected: isSelected,
      onSelected: (selected) {
        if (frequency == -1) {
          _showCustomFrequencyDialog();
        } else {
          setState(() {
            _selectedFrequency = frequency;
            _customFrequency = null;
            _generateDefaultSchedules();
          });
        }
      },
      selectedColor: AppColors.primary,
      checkmarkColor: Colors.white, // White checkmark when selected
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.grey[700],
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildScheduleTimesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Waktu Minum',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_scheduleTimes.length, (index) {
            return ActionChip(
              avatar: const Icon(Icons.access_time, size: 18),
              label: Text(_formatTime(_scheduleTimes[index])),
              onPressed: () => _pickTime(index),
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.primary),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMealRelationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aturan Makan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _mealRelations.entries.map((entry) {
            final isSelected = _selectedMealRelation == entry.key;
            
            // Different color scheme for "Bebas" (anytime)
            final Color selectedColor = entry.key == 'anytime' 
                ? Colors.grey[200]! 
                : Colors.green[100]!;
            final Color textColor = entry.key == 'anytime'
                ? (isSelected ? AppColors.primary : Colors.grey[700]!)
                : (isSelected ? Colors.green[800]! : Colors.grey[700]!);
            
            return ChoiceChip(
              label: Text(entry.value),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => _selectedMealRelation = entry.key);
              },
              selectedColor: selectedColor,
              labelStyle: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStockField() {
    return TextFormField(
      controller: _stockController,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: 'Total Stok Obat',
        hintText: 'Total stok saat ini ($_selectedUnit)',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Stok obat wajib diisi';
        }
        return null;
      },
    );
  }

  Widget _buildInstructionsField() {
    return TextFormField(
      controller: _instructionsController,
      maxLines: 3,
      decoration: InputDecoration(
        labelText: 'Instruksi Tambahan (Opsional)',
        hintText: 'Misal: Habiskan',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: _isLoading ? null : _saveMedication,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  _medications.isEmpty 
                      ? 'Simpan & Jadwalkan Obat'
                      : 'Simpan & Jadwalkan Obat',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}
