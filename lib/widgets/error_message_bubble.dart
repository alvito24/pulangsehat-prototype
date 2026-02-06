import 'package:flutter/material.dart';

/// Widget for displaying error messages in chat
/// 
/// Shows error with:
/// - Red/orange background
/// - Error icon
/// - Clear error message
/// - Retry suggestion
class ErrorMessageBubble extends StatelessWidget {
  final String message;
  final DateTime timestamp;

  const ErrorMessageBubble({
    Key? key,
    required this.message,
    required this.timestamp,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          border: Border.all(color: Colors.red.shade200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red.shade700,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.replaceAll('❌ ', ''),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.red.shade900,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ketuk tombol kirim untuk mencoba lagi',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red.shade700,
                      fontStyle: FontStyle.italic,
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
