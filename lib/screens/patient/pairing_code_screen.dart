import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:share_plus/share_plus.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_pairing_service.dart';

// Provide the UserPairingService to Riverpod
final userPairingServiceProvider = Provider<UserPairingService>((ref) {
  return UserPairingService();
});

// Model for State
class PairingCodeState {
  final String code;
  final DateTime expiresAt;
  
  PairingCodeState({required this.code, required this.expiresAt});
  
  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

// AsyncNotifier for Pairing Code
class PairingCodeNotifier extends AsyncNotifier<PairingCodeState> {
  @override
  Future<PairingCodeState> build() async {
    return await _fetchOrGet();
  }

  Future<PairingCodeState> _fetchOrGet() async {
    final response = await ref.read(userPairingServiceProvider).getOrGenerateCode();
    return PairingCodeState(
      code: response.pairingCode,
      expiresAt: response.expiresAt,
    );
  }

  Future<void> generateNew() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final response = await ref.read(userPairingServiceProvider).regenerateCode();
      return PairingCodeState(
        code: response.pairingCode, 
        expiresAt: response.expiresAt,
      );
    });
  }
}

final pairingCodeProvider = AsyncNotifierProvider<PairingCodeNotifier, PairingCodeState>(
  PairingCodeNotifier.new,
);

class PairingCodeScreen extends ConsumerStatefulWidget {
  const PairingCodeScreen({super.key});

  @override
  ConsumerState<PairingCodeScreen> createState() => _PairingCodeScreenState();
}

class _PairingCodeScreenState extends ConsumerState<PairingCodeScreen> {
  static const _primary = Color(0xFF7E0B48);

  @override
  void initState() {
    super.initState();
    // Use Provider.of with listen: false because we are accessing context outside Riverpod
    final authProvider = p.Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.currentUser?.role.name.toLowerCase() != 'patient') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
      return;
    }
  }

  void _shareCode(String code) {
    Share.share(
      'Halo! Gunakan kode ini untuk memantau jadwal obatku di PulangSehat 💊\n\n'
      'Kode: $code\n\n'
      'Buka aplikasi PulangSehat → Menu Hubungkan Pasien → Masukkan kode ini.',
      subject: 'Kode Akses PulangSehat',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = p.Provider.of<AuthProvider>(context).currentUser;
    final patientName = user?.name ?? 'Memuat...';
    // Dummy location for now as per Figma if user model doesn't have it
    const patientLocation = 'Telkom University, West Java'; 

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Referal Code',
          style: GoogleFonts.plusJakartaSans(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // [1] PROFILE SECTION
            Padding(
              padding: const EdgeInsets.only(top: 24.0),
              child: _buildProfileSection(patientName, patientLocation),
            ),
            const SizedBox(height: 24),

            // [2] CARD KODE AKSES
            _buildKodeAksesCard(context, ref),
            const SizedBox(height: 16),

            // [3] TOMBOL GENERATE ULANG
            Consumer(
              builder: (context, ref, _) {
                final state = ref.watch(pairingCodeProvider);
                final showGenerate = state.value?.isExpired == true || state.hasError;
                
                if (!showGenerate) return const SizedBox.shrink();
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton(
                    onPressed: () => ref.read(pairingCodeProvider.notifier).generateNew(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _primary),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: Text(
                      "Generate Kode Baru",
                      style: GoogleFonts.plusJakartaSans(
                        color: _primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // [4] INFO TILES
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _InfoTile(
                    iconData: Icons.medical_services_outlined,
                    label: "Mama",
                    value: "Ibu Siti",
                  ),
                  const SizedBox(height: 8),
                  _InfoTile(
                    iconData: Icons.history_rounded,
                    label: "Kunjungan Terakhir",
                    value: "12 Okt 2023 - 09:30",
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(String name, String location) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _primary, width: 2),
              ),
              child: CircleAvatar(
                radius: 48,
                backgroundColor: const Color(0xFFF1F5F9), // Placeholder gray
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: _primary,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Fitur ganti foto segera hadir')),
                  );
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit_rounded, color: Colors.white, size: 14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          name,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              location,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKodeAksesCard(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.people_alt_outlined, size: 40, color: _primary),
          const SizedBox(height: 8),
          Text(
            'Kode Akses Keluarga',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Berikan kode ini kepada keluarga Anda\nuntuk memantau dari jauh.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: Colors.grey,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          // Code Boxes
          Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(pairingCodeProvider);
              return state.when(
                loading: () => _buildShimmerBoxes(),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Gagal memuat kode. Coba lagi.',
                    style: GoogleFonts.plusJakartaSans(color: Colors.red),
                  ),
                ),
                data: (data) => _buildCodeBoxes(data.code),
              );
            },
          ),
          const SizedBox(height: 12),

          // Countdown Timer
          Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(pairingCodeProvider);
              return state.when(
                data: (data) {
                  if (data.isExpired) {
                    return Text(
                      'Kode telah kedaluwarsa',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }
                  return _CountdownTimer(
                    expiresAt: data.expiresAt,
                    onExpired: () {
                      // Trigger rebuild by invalidating or relying on consumer to auto-check
                      // Since we want to notify parent to show generate button, we could actually
                      // just let the UI naturally resolve state.isExpired on next tick, 
                      // but we force a quick redraw here.
                      setState(() {});
                    },
                  );
                },
                loading: () => const SizedBox(height: 16),
                error: (_, __) => const SizedBox(height: 16),
              );
            },
          ),

          const SizedBox(height: 16),

          // Share Button
          Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(pairingCodeProvider);
              final isButtonDisabled = state.isLoading ||
                  state.hasError ||
                  (state.value?.isExpired ?? true);

              return ElevatedButton(
                onPressed: isButtonDisabled
                    ? null
                    : () {
                        if (state.value != null) {
                          _shareCode(state.value!.code);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  disabledBackgroundColor: Colors.grey[300],
                  shape: const StadiumBorder(),
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.share_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      "Bagikan Kode",
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerBoxes() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        6,
        (index) => Container(
          margin: EdgeInsets.only(right: index < 5 ? 8 : 0),
          width: 48,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _primary.withOpacity(0.3)),
          ),
          child: const Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _primary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCodeBoxes(String code) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        6,
        (index) {
          final char = index < code.length ? code[index] : '';
          return Container(
            margin: EdgeInsets.only(right: index < 5 ? 8 : 0),
            width: 48,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _primary.withOpacity(0.3)),
            ),
            child: Center(
              child: Text(
                char,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _primary,
                ),
              ),
            ),
          );
        },
      ).toList(),
    );
  }
}

class _CountdownTimer extends StatefulWidget {
  final DateTime expiresAt;
  final VoidCallback onExpired;

  const _CountdownTimer({required this.expiresAt, required this.onExpired});

  @override
  State<_CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<_CountdownTimer> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _calculateRemaining();
        if (_remaining.isNegative) {
          _timer.cancel();
          widget.onExpired();
        } else {
          setState(() {});
        }
      }
    });
  }

  void _calculateRemaining() {
    _remaining = widget.expiresAt.difference(DateTime.now());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return const SizedBox.shrink(); // Handled by parent
    }

    final isUrgent = _remaining.inSeconds < 60;
    final minutes = _remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return Text(
      'Kode kedaluwarsa dalam: $minutes:$seconds',
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        color: isUrgent ? Colors.red : Colors.grey,
        fontWeight: isUrgent ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData iconData;
  final String label;
  final String value;

  const _InfoTile({
    required this.iconData,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE4F0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(iconData, color: const Color(0xFF7E0B48), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.grey),
        ],
      ),
    );
  }
}
