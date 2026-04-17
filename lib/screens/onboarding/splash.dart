import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart' as auth;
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
  
  // Auth checking state management
  bool _isCheckingAuth = false;
  String? _authError;
  bool _showConnectionError = false;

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

    final authProvider = Provider.of<auth.AuthProvider>(context, listen: false);
    
    // Show loading indicator to prevent UI blocking perception
    if (mounted) {
      setState(() {
        _isCheckingAuth = true;
        _authError = null;
        _showConnectionError = false;
      });
    }
    
    // Monitor connection state during auth check
    _monitorConnectionState(authProvider);
    
    // Perform auth check asynchronously without blocking UI
    try {
      // Use a timeout to prevent indefinite waiting
      await authProvider.checkAuthStatus().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('Auth status check timed out, proceeding with fallback');
          if (mounted) {
            setState(() {
              _authError = 'Connection timeout - using offline mode';
              _showConnectionError = true;
            });
          }
          // Don't throw error, just proceed with current state
        },
      );
    } catch (e) {
      debugPrint('Auth status check error (non-blocking): $e');
      
      if (mounted) {
        setState(() {
          _authError = _getErrorMessage(e);
          _showConnectionError = _isConnectionError(e);
        });
      }
      
      // Continue with current auth state rather than blocking
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingAuth = false;
        });
      }
    }

    if (!mounted) return;

    // Add delay for loading indicator visibility and smooth UX
    await Future.delayed(const Duration(milliseconds: 500));

    // Navigate based on current auth state
    if (authProvider.isAuthenticated && authProvider.currentUser != null) {
      final user = authProvider.currentUser!;

      // User sudah punya role dari backend, langsung ke home
      final route = user.role == UserRole.caregiver
          ? '/caregiver-home'
          : '/patient-home';
      
      // Use a slight delay to ensure smooth transition
      await Future.delayed(const Duration(milliseconds: 100));
      
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(route);
      }
    } else {
      // Navigate to Login Screen with fade transition
      // Add slight delay for smooth UX
      await Future.delayed(const Duration(milliseconds: 100));
      
      if (mounted) {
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
  }

  /// Monitor connection state during auth checking
  void _monitorConnectionState(auth.AuthProvider authProvider) {
    // Listen to connection state changes
    authProvider.addListener(() {
      if (!mounted) return;
      
      final connectionState = authProvider.connectionState;
      
      if (connectionState == auth.ConnectionState.disconnected) {
        setState(() {
          _showConnectionError = true;
          _authError = 'Connection lost - retrying...';
        });
      } else if (connectionState == auth.ConnectionState.reconnecting) {
        setState(() {
          _authError = 'Reconnecting...';
        });
      } else if (connectionState == auth.ConnectionState.connected && _showConnectionError) {
        setState(() {
          _showConnectionError = false;
          _authError = null;
        });
      }
    });
  }

  /// Get user-friendly error message
  String _getErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    
    if (errorStr.contains('timeout')) {
      return 'Connection timeout - please check your internet';
    } else if (errorStr.contains('connection') || errorStr.contains('network')) {
      return 'Network connection issue - retrying...';
    } else if (errorStr.contains('server')) {
      return 'Server temporarily unavailable';
    } else {
      return 'Authentication check failed - continuing offline';
    }
  }

  /// Check if error is connection-related
  bool _isConnectionError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('connection') || 
           errorStr.contains('network') || 
           errorStr.contains('timeout') ||
           errorStr.contains('lost connection');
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

            // 4. Loading Indicator and Status Messages
            if (_isCheckingAuth || _authError != null)
              Positioned(
                bottom: height * 0.25,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Loading indicator
                    if (_isCheckingAuth)
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Checking authentication...',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    // Error message
                    if (_authError != null && !_isCheckingAuth)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _showConnectionError 
                              ? AppColors.errorLight
                              : AppColors.warningLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _showConnectionError 
                                ? AppColors.error
                                : AppColors.warning,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _showConnectionError 
                                  ? Icons.wifi_off_rounded
                                  : Icons.info_outline_rounded,
                              color: _showConnectionError 
                                  ? AppColors.error
                                  : AppColors.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _authError!,
                                style: TextStyle(
                                  color: _showConnectionError 
                                      ? AppColors.error
                                      : AppColors.warning,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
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

  Widget _buildGradientOrb({required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            const Color(0xE6F4D6E4), // Thick pink gradient with 0.9 opacity
            const Color(0x00FFFFFF), // Transparent white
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
