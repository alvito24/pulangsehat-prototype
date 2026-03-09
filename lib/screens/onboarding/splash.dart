import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../models/user.dart';
import 'login_screen.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _plusFadeAnimations;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _logoSlideY;

  @override
  void initState() {
    super.initState();
    // Total animation time is roughly 2.5s (2500ms)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // 1. Plus shapes fade in with staggered delay
    // 8 shapes, staggered every 100ms. End duration: 500ms fade.
    _plusFadeAnimations = List.generate(8, (index) {
      final start = (index * 100) / 2500;
      var end = start + (500 / 2500);
      if (end > 1.0) end = 1.0;
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: Curves.easeIn),
        ),
      );
    });

    // 2. Logo icon: scale and fade
    // duration: 800ms, delay: 300ms -> interval: 300/2500 to 1100/2500
    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.44, curve: Curves.easeOutBack),
      ),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.44, curve: Curves.easeIn),
      ),
    );

    // 3. Logo text: slide up from 20px below
    // duration: 600ms, delay: 700ms -> interval: 700/2500 to 1300/2500
    // (We apply this to the whole logo since text and icon are in one image)
    _logoSlideY = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 0.52, curve: Curves.easeOut),
      ),
    );

    _controller.forward().then((_) {
      _onAnimationComplete();
    });
  }

  void _onAnimationComplete() async {
    debugPrint('Animation complete - Checking auth status...');

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.checkAuthStatus();

    if (!mounted) return;

    if (authProvider.isAuthenticated && authProvider.currentUser != null) {
      final user = authProvider.currentUser!;

      if (!user.isRoleSelected) {
        // Role not selected, go to role selection using PageRouteBuilder for transition
        Navigator.of(context).pushReplacementNamed('/role-selection');
      } else {
        // Navigate based on user role
        final route = user.role == UserRole.caregiver
            ? '/caregiver-home'
            : '/patient-home';
        Navigator.of(context).pushReplacementNamed(route);
      }
    } else {
      // Navigate to Login Screen with fade transition
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (context, animation, secondaryAnimation) =>
              const LoginScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            // 1. Background Gradients at corners (Glowing from exact corners)
            Positioned(
              top: -width * 0.5,
              left: -width * 0.5,
              child: _buildGradientOrb(size: width * 1.6),
            ),
            Positioned(
              bottom: -width * 0.5,
              right: -width * 0.5,
              child: _buildGradientOrb(size: width * 1.6),
            ),

            // 2. Scattered Plus Shapes (Medical Crosses from PNG)

            // TOP AREA
            Positioned(
              top: 0,
              right: width * 0.15,
              child: _PlusShape(
                width: 68,
                height: 37,
                assetName: 'medical-cross (5).png',
                opacity: _plusFadeAnimations[0],
              ),
            ),
            Positioned(
              top: height * 0.08,
              left: 0,
              child: _PlusShape(
                width: 107,
                height: 133,
                assetName: 'medical-cross (2).png',
                opacity: _plusFadeAnimations[1],
              ),
            ),
            Positioned(
              top: height * 0.16,
              right: 0,
              child: _PlusShape(
                width: 68,
                height: 68,
                assetName: 'medical-cross (4).png',
                opacity: _plusFadeAnimations[2],
              ),
            ),
            Positioned(
              top: height * 0.32,
              left: width * 0.28,
              child: _PlusShape(
                width: 28,
                height: 26,
                assetName: 'Icon.png',
                opacity: _plusFadeAnimations[3],
              ),
            ),

            // BOTTOM AREA
            Positioned(
              bottom: height * 0.30,
              left: width * 0.15,
              child: _PlusShape(
                width: 16,
                height: 16,
                assetName: 'medical-cross.png',
                opacity: _plusFadeAnimations[4],
              ),
            ),
            Positioned(
              bottom: height * 0.25,
              right: width * 0.23,
              child: _PlusShape(
                width: 28,
                height: 26,
                assetName: 'Icon (1).png',
                opacity: _plusFadeAnimations[5],
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              child: _PlusShape(
                width: 107,
                height: 198,
                assetName: 'medical-cross (3).png',
                opacity: _plusFadeAnimations[6],
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: _PlusShape(
                width: 156,
                height: 175,
                assetName: 'medical-cross (1).png',
                opacity: _plusFadeAnimations[7],
              ),
            ),

            // 3. Center Content (Raster Logo Text & Cross)
            Align(
              alignment: const Alignment(0, -0.05),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _logoSlideY.value),
                    child: Opacity(
                      opacity: _logoFade.value,
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: child,
                      ),
                    ),
                  );
                },
                child: Image.asset(
                  'assets/images/shapePlus/logos.png',
                  width: width * 0.65,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientOrb({required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            const Color(0xFFF4D6E4).withOpacity(0.9), // Thick pink gradient
            AppColors.white.withOpacity(0.0),
          ],
          stops: const [0.0, 1.0], // Fade smoothly
        ),
      ),
    );
  }
}

/// Uses Image.asset to render the PNG cross assets
class _PlusShape extends StatelessWidget {
  final double width;
  final double height;
  final String assetName;
  final Animation<double> opacity;

  const _PlusShape({
    required this.width,
    required this.height,
    required this.assetName,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: opacity,
      child: Image.asset(
        'assets/images/shapePlus/$assetName',
        width: width,
        height: height,
        fit: BoxFit.fill,
      ),
    );
  }
}
