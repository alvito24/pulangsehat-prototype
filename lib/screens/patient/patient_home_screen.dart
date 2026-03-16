import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/medication_service.dart';
import '../../widgets/timeline_week.dart';
import '../../widgets/medication_highlight_card.dart';
import '../../widgets/medication_list_item.dart';
import '../../widgets/medication_detail_sheet.dart';
import '../../utils/dummy_data.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen>
    with TickerProviderStateMixin {
  DateTime _selectedDate = DateTime.now();
  final MedicationService _medService = MedicationService();

  // API state
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  Map<String, dynamic>? _highlightData;
  List<Map<String, dynamic>> _schedules = [];

  // ── Animation controllers ──
  late AnimationController _entryController;

  late Animation<double> _topBarFade;
  late Animation<Offset> _topBarSlide;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _timelineFade;
  late Animation<double> _timelineScale;
  late Animation<double> _highlightFade;
  late Animation<Offset> _highlightSlide;
  late Animation<double> _contentFade;

  static const _totalDuration = 1000;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadSchedule();
  }

  void _setupAnimations() {
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalDuration),
    );

    double ms(int v) => v / _totalDuration;

    _topBarFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(0), ms(400), curve: Curves.easeOut),
      ),
    );
    _topBarSlide = Tween(begin: const Offset(0, -0.15), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entryController,
            curve: Interval(ms(0), ms(400), curve: Curves.easeOut),
          ),
        );

    _headerFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(150), ms(550), curve: Curves.easeOut),
      ),
    );
    _headerSlide = Tween(begin: const Offset(-0.12, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entryController,
            curve: Interval(ms(150), ms(550), curve: Curves.easeOut),
          ),
        );

    _timelineFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(250), ms(650), curve: Curves.easeOutBack),
      ),
    );
    _timelineScale = Tween(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(250), ms(650), curve: Curves.easeOutBack),
      ),
    );

    _highlightFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(350), ms(850), curve: Curves.easeOutCubic),
      ),
    );
    _highlightSlide = Tween(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entryController,
            curve: Interval(ms(350), ms(850), curve: Curves.easeOutCubic),
          ),
        );

    _contentFade = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Interval(ms(450), ms(1000), curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _loadSchedule({DateTime? date}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final data = date != null
          ? await _medService.getScheduleByDate(date)
          : await _medService.getTodaySchedule();

      if (!mounted) return;

      final schedulesList =
          (data['schedules'] as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];

      setState(() {
        // Fallback to dummy data if API data is empty (Dev mode)
        _highlightData = (data['highlight'] as Map<String, dynamic>?) ?? DummyData.highlightMedication;
        _schedules = schedulesList.isEmpty ? DummyData.schedules : schedulesList;
        _isLoading = false;
      });

      _entryController.reset();
      _entryController.forward();
    } catch (e) {
      if (!mounted) return;
      
      // Fallback to dummy data on error (Dev mode)
      setState(() {
        _highlightData = DummyData.highlightMedication;
        _schedules = DummyData.schedules;
        _isLoading = false;
      });

      // Still log the error to debug console if needed later
      debugPrint('API Error falling back to dummy data: $e');
      
      _entryController.reset();
      _entryController.forward();
    }
  }

  Future<void> _confirmTaken(String scheduleId) async {
    try {
      await _medService.confirmScheduleTaken(scheduleId);
      if (!mounted) return;

      // Update local state
      setState(() {
        // Mark schedule as taken
        for (int i = 0; i < _schedules.length; i++) {
          if (_schedules[i]['id'] == scheduleId) {
            _schedules[i]['isTaken'] = true;
          }
        }
        // Update highlight if it was the confirmed one
        if (_highlightData != null && _highlightData!['id'] == scheduleId) {
          _highlightData!['isTaken'] = true;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Medication marked as taken ✓'),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF7E0B48),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF0F172A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadSchedule(date: picked);
    }
  }

  void _onDateSelected(DateTime date) {
    setState(() => _selectedDate = date);
    _loadSchedule(date: date);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userName = authProvider.currentUser?.name ?? 'User';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _entryController,
          builder: (context, _) {
            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // ── 1. Top Bar ──
                SliverToBoxAdapter(
                  child: SlideTransition(
                    position: _topBarSlide,
                    child: FadeTransition(
                      opacity: _topBarFade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildTopBar(userName),
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),

                // ── 2. Section Header ──
                SliverToBoxAdapter(
                  child: SlideTransition(
                    position: _headerSlide,
                    child: FadeTransition(
                      opacity: _headerFade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildSectionHeader(),
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // ── 3. Timeline Card ──
                SliverToBoxAdapter(
                  child: FadeTransition(
                    opacity: _timelineFade,
                    child: ScaleTransition(
                      scale: _timelineScale,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TimelineWeek(
                          selectedDate: _selectedDate,
                          onDateSelected: _onDateSelected,
                        ),
                      ),
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 16)),

                // ── Content area: Loading / Error / Empty / Data ──
                if (_isLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF7E0B48),
                        ),
                      ),
                    ),
                  )
                else if (_hasError)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildErrorState(),
                    ),
                  )
                else if (_schedules.isEmpty)
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _contentFade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildEmptyState(),
                      ),
                    ),
                  )
                else ...[
                  // ── 4. Highlight Medication Card ──
                  if (_highlightData != null)
                    SliverToBoxAdapter(
                      child: SlideTransition(
                        position: _highlightSlide,
                        child: FadeTransition(
                          opacity: _highlightFade,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _buildHighlightCard(),
                          ),
                        ),
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // Medication list header
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _contentFade,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Text(
                              'Time',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(width: 60),
                            Text(
                              'Medication',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 12)),

                  // ── 5. Medication List Items ──
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final med = _schedules[index];
                        final showTime =
                            index == 0 ||
                            _schedules[index]['time'] !=
                                _schedules[index - 1]['time'];
                        final isTaken = med['isTaken'] == true;

                        return FadeTransition(
                          opacity: _contentFade,
                          child: Opacity(
                            opacity: isTaken ? 0.5 : 1.0,
                            child: MedicationListItem(
                              time: med['time'] ?? '',
                              timeUnit: med['unit'] ?? 'WIB',
                              name: med['name'] ?? '',
                              dose: med['dosage'] ?? '',
                              mealRelation: med['mealTiming'] ?? '',
                              showTimeLabel: showTime,
                              onTap: () => _openDetailSheet(med),
                            ),
                          ),
                        );
                      }, childCount: _schedules.length),
                    ),
                  ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHighlightCard() {
    final h = _highlightData!;
    final isTaken = h['isTaken'] == true;

    return MedicationHighlightCard(
      name: '${h['name']} – ${h['dosage']}',
      type: h['type'] ?? 'Medication',
      time: '${h['scheduledTime']} WIB',
      mealRelation: h['mealTiming'] ?? '',
      isTaken: isTaken,
      onConfirm: isTaken ? null : () => _confirmTaken(h['id']),
    );
  }

  void _openDetailSheet(Map<String, dynamic> med) {
    showMedicationDetailSheet(
      context,
      scheduleId: med['id'] ?? '',
      name: med['name'] ?? '',
      dose: med['dosage'] ?? '',
      mealTiming: med['mealTiming'] ?? '',
      time: med['time'] ?? '',
      timeUnit: med['unit'] ?? 'WIB',
      notes: med['notes'],
      isTaken: med['isTaken'] == true,
      onConfirmTaken: () async {
        await _confirmTaken(med['id']);
        // Reload data after confirm
        _loadSchedule(date: _selectedDate);
      },
    );
  }

  Widget _buildErrorState() {
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(Icons.error_outline_rounded, size: 56, color: Colors.red.shade300),
        const SizedBox(height: 16),
        Text(
          'Failed to load schedule',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _errorMessage,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xFF64748B),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () => _loadSchedule(date: _selectedDate),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(
            'Retry',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7E0B48),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Column(
      children: [
        const SizedBox(height: 40),
        Icon(
          Icons.event_available_rounded,
          size: 64,
          color: const Color(0xFFCBD5E1),
        ),
        const SizedBox(height: 16),
        Text(
          'No medications scheduled',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'You have no medications scheduled for this day.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xFF94A3B8),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTopBar(String userName) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF7E0B48),
              width: 1.5,
            ),
          ),
          child: CircleAvatar(
            backgroundColor: const Color(0xFFEDE9FE),
            child: Text(
              userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF7E0B48),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Hi, ',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                TextSpan(
                  text: userName,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF7E0B48),
          ),
          child: IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 22),
            color: Colors.white,
            onPressed: () {
              Navigator.pushNamed(context, '/notifications');
            },
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader() {
    final dateFormatted = DateFormat('d MMMM yyyy').format(_selectedDate);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "Today's Schedule",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
          ),
        ),
        GestureDetector(
          onTap: _pickDate,
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 18,
                color: Color(0xFF7E0B48),
              ),
              const SizedBox(width: 6),
              Text(
                dateFormatted,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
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
