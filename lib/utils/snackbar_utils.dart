import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Utility class untuk menampilkan SnackBar yang konsisten
/// dan tidak mengganggu layout (menggunakan Overlay untuk posisi absolut)
class SnackBarUtils {
  /// Show success snackbar
  static void showSuccess(BuildContext context, String message, {Duration? duration}) {
    _showOverlaySnackBar(
      context,
      message: message,
      icon: Icons.check_circle_rounded,
      backgroundColor: Colors.green,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  /// Show error snackbar
  static void showError(BuildContext context, String message, {Duration? duration}) {
    _showOverlaySnackBar(
      context,
      message: message,
      icon: Icons.error_rounded,
      backgroundColor: Colors.red,
      duration: duration ?? const Duration(seconds: 4),
    );
  }

  /// Show info snackbar
  static void showInfo(BuildContext context, String message, {Duration? duration}) {
    _showOverlaySnackBar(
      context,
      message: message,
      icon: Icons.info_rounded,
      backgroundColor: Colors.blue,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  /// Show warning snackbar
  static void showWarning(BuildContext context, String message, {Duration? duration}) {
    _showOverlaySnackBar(
      context,
      message: message,
      icon: Icons.warning_rounded,
      backgroundColor: Colors.orange,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  /// Show loading snackbar (dismissible manually)
  static void showLoading(BuildContext context, String message) {
    _showOverlaySnackBar(
      context,
      message: message,
      isLoading: true,
      backgroundColor: Colors.grey[800]!,
      duration: const Duration(days: 1), // Very long, dismiss manually
    );
  }

  /// Hide current snackbar
  static void hide(BuildContext context) {
    // Hide overlay snackbar if exists
    _hideOverlaySnackBar();
  }

  // Overlay entry for custom snackbar
  static OverlayEntry? _overlayEntry;

  /// Internal method to show overlay snackbar
  static void _showOverlaySnackBar(
    BuildContext context, {
    required String message,
    IconData? icon,
    bool isLoading = false,
    required Color backgroundColor,
    required Duration duration,
  }) {
    // Remove existing overlay if any
    _hideOverlaySnackBar();

    final overlay = Overlay.of(context);
    
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: 96, // Fixed position above bottom nav (80px nav + 16px spacing)
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 300),
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: child,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, color: Colors.white, size: 24),
                  if (isLoading || icon != null) const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_overlayEntry!);

    // Auto dismiss after duration (unless it's loading)
    if (!isLoading && duration.inDays < 1) {
      Future.delayed(duration, () {
        _hideOverlaySnackBar();
      });
    }
  }

  /// Hide overlay snackbar
  static void _hideOverlaySnackBar() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  /// Show custom snackbar with action
  static void showWithAction(
    BuildContext context,
    String message, {
    required String actionLabel,
    required VoidCallback onAction,
    Color? backgroundColor,
    Duration? duration,
  }) {
    // Remove existing overlay if any
    _hideOverlaySnackBar();

    final overlay = Overlay.of(context);
    final bgColor = backgroundColor ?? Colors.grey[800]!;
    
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: 96, // Fixed position above bottom nav
        left: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 300),
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: child,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      message,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () {
                      _hideOverlaySnackBar();
                      onAction();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    child: Text(
                      actionLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_overlayEntry!);

    // Auto dismiss after duration
    Future.delayed(duration ?? const Duration(seconds: 4), () {
      _hideOverlaySnackBar();
    });
  }
}
