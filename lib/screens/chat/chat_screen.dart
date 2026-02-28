// ⚠️ DEPRECATED: This screen uses mock AI responses via AppState.
// The real AI consultation screen is consultation_screen.dart
// which uses ConsultationProvider with WebSocket.
// This file is kept only to prevent import errors from legacy references.
// TODO: Remove this file and update any remaining references to use ConsultationScreen.

import 'package:flutter/material.dart';
import '../../core/theme.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten AI'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.smart_toy_outlined,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Gunakan Konsultasi AI',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Fitur chat telah dipindahkan ke halaman Konsultasi',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
