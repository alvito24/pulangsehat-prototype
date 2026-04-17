import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/family_member_card.dart';
import '../../services/family_sync_service.dart';
import '../../services/medication_socket_service.dart';

// ─────────────────────────────────────────
// SYNC STATUS SCREEN — Patient side
// Shows connected family / caregivers with live sync indicators.
// ─────────────────────────────────────────

class SyncStatusScreen extends StatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  State<SyncStatusScreen> createState() => _SyncStatusScreenState();
}

class _SyncStatusScreenState extends State<SyncStatusScreen> {
  // ── Palette ──
  static const _primary = Color(0xFF7E0B48);
  static const _accent = Color(0xFFE41482);
  static const _pageBg = Color(0xFFF8FAFC);

  final FamilySyncService _familySyncService = FamilySyncService();
  final MedicationSocketService _socketService = MedicationSocketService();

  // ── Toggle state ──
  bool _isLocationSharing = true;
  bool _isHealthAlerts = true;

  // ── Data state ──
  List<FamilyMemberModel> _familyMembers = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    _setupWebSocket();
  }

  @override
  void dispose() {
    _socketService.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _familySyncService.getConnectedFamily();
      final membersData = data['members'] as List;
      final settings = data['settings'] as Map<String, dynamic>;

      setState(() {
        _familyMembers = membersData
            .map((e) => FamilyMemberModel.fromJson(e))
            .toList();
        _isLocationSharing = settings['isLocationSharing'] ?? true;
        _isHealthAlerts = settings['isHealthAlerts'] ?? true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _setupWebSocket() async {
    try {
      await _socketService.connect();

      _socketService.familySyncUpdates.listen((data) {
        // e.g. Handle status updates if need be
      });

      _socketService.familyMemberConnected.listen((data) {
        _loadData(); // Just reload to be safe
      });

      _socketService.familyMemberDisconnected.listen((data) {
        _loadData();
      });

      _socketService.vitalsUpdates.listen((data) {
        // Update vitals
      });
    } catch (e) {
      print('WebSocket failed: $e');
    }
  }

  Future<void> _updateSettings(bool isLoc, bool isHealth) async {
    setState(() {
      _isLocationSharing = isLoc;
      _isHealthAlerts = isHealth;
    });
    await _familySyncService.updateSyncSettings(isLoc, isHealth);
  }

  void _showDisconnectDialog(FamilyMemberModel member) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect Member'),
        content: Text('Are you sure you want to disconnect from ${member.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final success = await _familySyncService.disconnectFamily(member.caregiverId);
              if (success) _loadData();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // [1] Sync Status Banner
              _buildSyncBanner(),
              const SizedBox(height: 16),

              // [2] Add Family Member Button
              _buildAddFamilyButton(),
              const SizedBox(height: 24),

              // [3] Section Title
              Text(
                'Connected Family',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),

              // [4] Connected Family List
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null)
                Center(
                  child: Column(
                    children: [
                      Text('Error: $_error', style: const TextStyle(color: Colors.red)),
                      TextButton(onPressed: _loadData, child: const Text('Retry')),
                    ],
                  ),
                )
              else if (_familyMembers.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No connected family members yet',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  ),
                )
              else
                ..._familyMembers.map((m) => GestureDetector(
                      onLongPress: () => _showDisconnectDialog(m),
                      child: FamilyMemberCard(
                        member: FamilyMember(
                          name: m.name,
                          relation: m.relation ?? 'Family',
                          status: m.syncStatus,
                          bpm: m.heartRate != null ? '${m.heartRate} Bpm' : '84 Bpm',
                          avatarUrl: m.avatarUrl,
                        ),
                      ),
                    )),
              const SizedBox(height: 24),

              // [5] Settings Section
              _buildSettingsCard(),

              // Bottom padding for bottom nav
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),

      // ── Bottom navigation ──
      bottomNavigationBar: _buildGlassBottomNav(context),
      floatingActionButton: _buildQrFab(context),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  // ─────────────────────────────────────────
  // [1] SYNC STATUS BANNER
  // ─────────────────────────────────────────

  Widget _buildSyncBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primary, _accent],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SYNC STATUS',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 18,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Keep your family informed about your health journey. '
            'Connected members can see your health updates in real-time.',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // [2] ADD FAMILY MEMBER BUTTON
  // ─────────────────────────────────────────

  Widget _buildAddFamilyButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_accent, _primary],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: _primary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: () async {
            await Navigator.of(context).pushNamed('/pairing-code');
            // Refresh data when returning from pairing code screen
            _loadData();
          },
          icon: const Icon(Icons.person_add_rounded, color: Colors.white),
          label: Text(
            'Add Family Member',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(32),
            ),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // [5] SETTINGS CARD
  // ─────────────────────────────────────────

  Widget _buildSettingsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.location_on_outlined,
            label: 'Live Location Sharing',
            value: _isLocationSharing,
            onChanged: (v) => _updateSettings(v, _isHealthAlerts),
          ),
          Divider(
            height: 1,
            color: Colors.grey.withOpacity(0.15),
            indent: 16,
            endIndent: 16,
          ),
          _buildSettingsTile(
            icon: Icons.medical_services_outlined,
            label: 'Vitals & Health Alerts',
            value: _isHealthAlerts,
            onChanged: (v) => _updateSettings(_isLocationSharing, v),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: _primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: _primary,
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // GLASS BOTTOM NAV
  // ─────────────────────────────────────────

  Widget _buildGlassBottomNav(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.7),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: Colors.white.withOpacity(0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: BottomNavigationBar(
              elevation: 0,
              backgroundColor: Colors.transparent,
              currentIndex: 4, // Profile tab active
              onTap: (index) {
                if (index == 2) return; // center FAB gap
                switch (index) {
                  case 0:
                    Navigator.of(context)
                        .pushReplacementNamed('/patient-home');
                    break;
                  case 1:
                    Navigator.of(context)
                        .pushReplacementNamed('/schedule');
                    break;
                  case 3:
                    Navigator.of(context)
                        .pushReplacementNamed('/report');
                    break;
                  case 4:
                    Navigator.of(context)
                        .pushReplacementNamed('/profile');
                    break;
                }
              },
              type: BottomNavigationBarType.fixed,
              selectedItemColor: _primary,
              unselectedItemColor: const Color(0xFF94A3B8),
              selectedLabelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.medication_outlined),
                  activeIcon: Icon(Icons.medication_rounded),
                  label: 'Meds',
                ),
                BottomNavigationBarItem(
                  icon: SizedBox.shrink(),
                  label: '',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.assessment_outlined),
                  activeIcon: Icon(Icons.assessment_rounded),
                  label: 'Report',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // QR FAB
  // ─────────────────────────────────────────

  Widget _buildQrFab(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [_primary, _accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: FloatingActionButton(
        heroTag: 'sync_qr_fab',
        onPressed: () => Navigator.of(context).pushNamed('/camera-scan'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }
}
