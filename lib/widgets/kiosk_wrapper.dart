import 'package:flutter/material.dart';
import 'package:kiosk_mode/kiosk_mode.dart';

class KioskWrapper extends StatefulWidget {
  final Widget child;

  const KioskWrapper({
    super.key,
    required this.child,
  });

  @override
  State<KioskWrapper> createState() => _KioskWrapperState();
}

class _KioskWrapperState extends State<KioskWrapper> {
  late Stream<KioskMode> _kioskModeStream;

  @override
  void initState() {
    super.initState();
    _kioskModeStream = watchKioskMode();
    _attemptStartKioskMode();
  }

  Future<void> _attemptStartKioskMode() async {
    try {
      await startKioskMode();
    } catch (e) {
      debugPrint('Error starting kiosk mode: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<KioskMode>(
      stream: _kioskModeStream,
      builder: (context, snapshot) {
        // We can expose the mode (snapshot.data) to children if needed.
        // For now, we simply wrap the child. 
        // We could add a visual indicator here if desired.
        return widget.child;
      },
    );
  }
}
