import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_service.dart';
import '../../models/user.dart';
import 'login_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  final Map<String, dynamic>? registrationData;

  const RoleSelectionScreen({super.key, this.registrationData});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with TickerProviderStateMixin {
  String? _selectedRole; // null, 'PATIENT', or 'FAMILY_CAREGIVER'
  bool _isLoading = false;

  // Animations
  late AnimationController _animationController;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _card1Fade;
  late Animation<Offset> _card1Slide;
  late Animation<double> _card2Fade;
  late Animation<Offset> _card2Slide;
  late Animation<double> _bottomFade;

  // Card scale states
  double _card1Scale = 1.0;
  double _card2Scale = 1.0;

  @override
  void initState() {
    super.initState();

    // Total animation duration max(0+500, 200+500, 350+500, 500+400) = 900ms
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // 1. Title: 500ms, easeOut, delay 0ms (0.0 to 0.555)
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.555, curve: Curves.easeOut),
      ),
    );
    _titleSlide =
        Tween<Offset>(
          begin: const Offset(0, -0.3), // Slide down from top
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.0, 0.555, curve: Curves.easeOut),
          ),
        );

    // 2. Card 1 (Pasien): 500ms, easeOutCubic, delay 200ms (0.222 to 0.777)
    _card1Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.222, 0.777, curve: Curves.easeOutCubic),
      ),
    );
    _card1Slide =
        Tween<Offset>(
          begin: const Offset(0, 0.2), // Slide up from bottom
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.222, 0.777, curve: Curves.easeOutCubic),
          ),
        );

    // 3. Card 2 (Keluarga): 500ms, easeOutCubic, delay 350ms (0.388 to 0.944)
    _card2Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.388, 0.944, curve: Curves.easeOutCubic),
      ),
    );
    _card2Slide =
        Tween<Offset>(
          begin: const Offset(0, 0.2), // Slide up from bottom
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.388, 0.944, curve: Curves.easeOutCubic),
          ),
        );

    // 4. Bottom button section: fade in (duration: 400ms, delay: 500ms -> 0.555 to 1.0)
    _bottomFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.555, 1.0, curve: Curves.linear),
      ),
    );

    // Start staggered animation
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleContinue() async {
    if (_selectedRole != null && !_isLoading) {
      setState(() => _isLoading = true);

      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final apiRoleStr = _selectedRole == 'PATIENT' ? 'patient' : 'caregiver';

        // Check if this is from registration flow (has registrationData)
        if (widget.registrationData != null) {
          // NEW FLOW: Register user with selected role
          final data = widget.registrationData!;
          final success = await authProvider.register(
            name: data['name'],
            email: data['email'],
            password: data['password'],
            phoneNumber: data['phoneNumber'],
            role: apiRoleStr == 'patient'
                ? UserRole.patient
                : UserRole.caregiver,
            address: data['address'],
            gender: data['gender'],
            dateOfBirth: data['dateOfBirth'],
          );

          if (!success) {
            _showError(
              authProvider.errorMessage ??
                  'Pendaftaran gagal. Silakan coba lagi.',
            );
            if (mounted) setState(() => _isLoading = false);
            return;
          }

          // Upload profile image if exists
          if (data['profileImagePath'] != null) {
            try {
              debugPrint('[RoleSelection] Starting profile image upload...');
              debugPrint(
                '[RoleSelection] Image path: ${data['profileImagePath']}',
              );

              // Longer delay to ensure token is fully saved
              await Future.delayed(const Duration(milliseconds: 1000));

              final imagePath = await UserService().uploadProfileImage(
                data['profileImagePath'],
              );
              debugPrint(
                '[RoleSelection] Image uploaded successfully: $imagePath',
              );

              await authProvider.refreshProfile();
              debugPrint('[RoleSelection] Profile refreshed');
            } catch (e) {
              debugPrint('[RoleSelection] Failed to upload profile image: $e');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Pendaftaran berhasil, tetapi gagal mengunggah foto profil: ${e.toString()}',
                    ),
                    backgroundColor: Colors.orange,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          }

          if (!mounted) return;
          // Navigate to appropriate home (use pushReplacementNamed to clear stack)
          final route = apiRoleStr == 'caregiver'
              ? '/caregiver-home'
              : '/patient-home';
          Navigator.pushNamedAndRemoveUntil(context, route, (route) => false);
        } else {
          // OLD FLOW: Update existing user role (for users who already registered)
          final userService = UserService();
          final success = await userService.updateRole(apiRoleStr);

          if (success) {
            await authProvider.refreshProfile();
            if (!mounted) return;
            final route = apiRoleStr == 'caregiver'
                ? '/caregiver-home'
                : '/patient-home';
            Navigator.pushNamedAndRemoveUntil(context, route, (route) => false);
          } else {
            _showError('Gagal menyimpan peran. Silakan coba lagi.');
          }
        }
      } catch (e) {
        _showError('Terjadi kesalahan. Silakan coba lagi.');
        debugPrint('Role selection error: $e');
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleCardTapDown(String roleKey) {
    setState(() {
      if (roleKey == 'PATIENT') _card1Scale = 0.97;
      if (roleKey == 'FAMILY_CAREGIVER') _card2Scale = 0.97;
    });
  }

  void _handleCardTapUp(String roleKey) {
    setState(() {
      if (roleKey == 'PATIENT') _card1Scale = 1.0;
      if (roleKey == 'FAMILY_CAREGIVER') _card2Scale = 1.0;
      _selectedRole = roleKey;
    });
  }

  void _handleCardTapCancel(String roleKey) {
    setState(() {
      if (roleKey == 'PATIENT') _card1Scale = 1.0;
      if (roleKey == 'FAMILY_CAREGIVER') _card2Scale = 1.0;
    });
  }

  Widget _buildGradientOrb({required double size, Color? color}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color ?? const Color(0xFFF4D6E4).withValues(alpha: 0.9),
            AppColors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }

  Widget _buildRoleCard({
    required String roleKey,
    required String title,
    required String subtitle,
    required String imagePath,
  }) {
    final bool isSelected = _selectedRole == roleKey;
    final double scale = roleKey == 'PATIENT' ? _card1Scale : _card2Scale;

    return GestureDetector(
      onTapDown: (_) => _handleCardTapDown(roleKey),
      onTapUp: (_) => _handleCardTapUp(roleKey),
      onTapCancel: () => _handleCardTapCancel(roleKey),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutBack, // Spring back effect
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF7E0B48).withValues(alpha: 0.3),
                    const Color(0xFFE41482).withValues(alpha: 0.2),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image Section
                  Padding(
                    padding: const EdgeInsets.only(top: 24.0, bottom: 16.0),
                    child: Image.asset(
                      imagePath,
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ),
                  // Text Section
                  Container(
                    color: Colors.white.withValues(alpha: 0.9),
                    padding: const EdgeInsets.symmetric(
                      vertical: 16.0,
                      horizontal: 20.0,
                    ),
                    child: Column(
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.cardTitleColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: AppColors.cardSubtitleColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            // Background Gradients (bottom)
            Positioned(
              bottom: -width * 0.4, // Geser sedikit ke atas
              left: -width * 0.2, // Posisikan lebih di tengah
              right: -width * 0.2,
              child: _buildGradientOrb(
                size: width * 1.5, // Perbesar ukurannya
                color: const Color(0xFFE41482).withValues(alpha: 0.25),
              ),
            ),

            // Back Button
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.primary,
                ),
                onPressed: () async {
                  if (widget.registrationData != null) {
                    // From registration flow - go back to register screen
                    Navigator.pop(context);
                  } else {
                    // From settings/profile - logout and go to login
                    final authProvider = Provider.of<AuthProvider>(
                      context,
                      listen: false,
                    );
                    await authProvider.logout();
                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  }
                },
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  // Title Animated
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Text(
                        'Pilih Peran Anda',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Cards Section (Scrollable if needed, but flex takes remaining space)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        children: [
                          FadeTransition(
                            opacity: _card1Fade,
                            child: SlideTransition(
                              position: _card1Slide,
                              child: _buildRoleCard(
                                roleKey: 'PATIENT',
                                title: 'Saya Pasien',
                                subtitle: '(Yang sedang masa pemulihan)',
                                imagePath: 'assets/images/pasien.png',
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FadeTransition(
                            opacity: _card2Fade,
                            child: SlideTransition(
                              position: _card2Slide,
                              child: _buildRoleCard(
                                roleKey: 'FAMILY_CAREGIVER',
                                title: 'Saya Keluarga / Pengasuh',
                                subtitle: '(Yang merawat pasien)',
                                imagePath: 'assets/images/pengasuh.png',
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Section Animated
                  FadeTransition(
                    opacity: _bottomFade,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _selectedRole != null
                                    ? AppColors.primary
                                    : Colors.grey.shade300,
                                foregroundColor: _selectedRole != null
                                    ? Colors.white
                                    : Colors.grey.shade500,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: (_selectedRole != null && !_isLoading)
                                  ? _handleContinue
                                  : null,
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Lanjutkan'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Pilihan ini dapat diubah nanti di pengaturan akun.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          // Add some padding at the very bottom to account for devices with home indicators
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
