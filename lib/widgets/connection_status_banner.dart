import 'package:flutter/material.dart';

/// Widget that displays a banner when connection is lost
/// 
/// Features:
/// - Orange color scheme
/// - Wifi off icon
/// - Disconnection message
/// - Retry button
class ConnectionStatusBanner extends StatelessWidget {
  const ConnectionStatusBanner({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.orange[100],
      child: Row(
        children: [
          Icon(
            Icons.wifi_off,
            color: Colors.orange[900],
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Koneksi terputus. Mencoba menyambung kembali...',
              style: TextStyle(
                color: Colors.orange[900],
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              // Manual reconnection would be handled by AppState
              // For now, this is a placeholder
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Mencoba menyambung kembali...'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
