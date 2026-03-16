import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/medication_service.dart';

/// Shows the medication detail bottom sheet.
/// Accepts schedule data passed from the home screen list,
/// then fetches full medication detail from the API.
void showMedicationDetailSheet(
  BuildContext context, {
  required String scheduleId,
  required String name,
  required String dose,
  required String mealTiming,
  required String time,
  String timeUnit = 'WIB',
  String? notes,
  bool isTaken = false,
  VoidCallback? onConfirmTaken,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _MedicationDetailSheet(
      scheduleId: scheduleId,
      name: name,
      dose: dose,
      mealTiming: mealTiming,
      time: time,
      timeUnit: timeUnit,
      notes: notes,
      isTaken: isTaken,
      onConfirmTaken: onConfirmTaken,
    ),
  );
}

class _MedicationDetailSheet extends StatefulWidget {
  final String scheduleId;
  final String name;
  final String dose;
  final String mealTiming;
  final String time;
  final String timeUnit;
  final String? notes;
  final bool isTaken;
  final VoidCallback? onConfirmTaken;

  const _MedicationDetailSheet({
    required this.scheduleId,
    required this.name,
    required this.dose,
    required this.mealTiming,
    required this.time,
    required this.timeUnit,
    this.notes,
    this.isTaken = false,
    this.onConfirmTaken,
  });

  @override
  State<_MedicationDetailSheet> createState() => _MedicationDetailSheetState();
}

class _MedicationDetailSheetState extends State<_MedicationDetailSheet> {
  bool _confirming = false;
  late bool _isTaken;

  // Display values (from passed data; could be enriched by API later)
  late String _name;
  late String _dose;
  late String _mealTiming;
  late String _time;
  late String _timeUnit;
  late String _notes;
  String _frequency = 'Every day';
  String _dosageDetail = '';

  @override
  void initState() {
    super.initState();
    _isTaken = widget.isTaken;
    _name = widget.name;
    _dose = widget.dose;
    _mealTiming = widget.mealTiming;
    _time = widget.time;
    _timeUnit = widget.timeUnit;
    _notes = widget.notes ?? 'Minum dengan air putih';
    _dosageDetail = _dose;
  }

  Future<void> _handleConfirm() async {
    if (_confirming || _isTaken) return;
    setState(() => _confirming = true);

    try {
      final service = MedicationService();
      await service.confirmScheduleTaken(widget.scheduleId);

      if (!mounted) return;
      setState(() {
        _isTaken = true;
        _confirming = false;
      });

      Navigator.pop(context);
      widget.onConfirmTaken?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: Column(
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),

                // Medication image
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7E0B48),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7E0B48).withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.medication_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 20),

                // Medication name
                Text(
                  _name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),

                // Subtitle
                Text(
                  _dose,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Divider
                const Divider(color: Color(0xFFE2E8F0), thickness: 1),
                const SizedBox(height: 16),

                // Info rows
                _buildInfoRow(
                  Icons.access_time_rounded,
                  'Schedule time',
                  '$_time $_timeUnit',
                ),
                const SizedBox(height: 14),
                _buildInfoRow(
                  Icons.restaurant_rounded,
                  'Meal timing',
                  _mealTiming,
                ),
                const SizedBox(height: 14),
                _buildInfoRow(
                  Icons.calendar_today_rounded,
                  'Frequency',
                  _frequency,
                ),
                const SizedBox(height: 14),
                _buildInfoRow(
                  Icons.medication_rounded,
                  'Dosage',
                  _dosageDetail,
                ),
                const SizedBox(height: 14),
                _buildInfoRow(Icons.info_outline_rounded, 'Notes', _notes),
                const SizedBox(height: 28),

                // Confirm taken button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: (_isTaken || _confirming)
                        ? null
                        : _handleConfirm,
                    icon: _confirming
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isTaken
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 20,
                          ),
                    label: Text(
                      _isTaken ? 'Already Taken ✓' : 'Confirm Taken',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isTaken
                          ? Colors.grey.shade400
                          : const Color(0xFF7E0B48),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                      disabledBackgroundColor: Colors.grey.shade400,
                      disabledForegroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFF7E0B48).withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF7E0B48), size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
