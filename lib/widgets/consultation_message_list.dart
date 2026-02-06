import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/consultation_provider.dart';
import '../models/chat_message.dart';
import 'message_bubble.dart';
import 'processing_indicator.dart';
import 'error_message_bubble.dart';

/// Widget that displays the list of consultation messages
/// 
/// Features:
/// - Efficient rendering with ListView.builder
/// - Auto-scroll to latest message
/// - Loading indicator while fetching history
/// - Empty state when no messages
/// - Renders processing indicators and message bubbles
class ConsultationMessageList extends StatefulWidget {
  const ConsultationMessageList({Key? key}) : super(key: key);

  @override
  State<ConsultationMessageList> createState() =>
      _ConsultationMessageListState();
}

class _ConsultationMessageListState extends State<ConsultationMessageList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Auto-scroll to bottom when new message is added
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConsultationProvider>(
      builder: (context, provider, child) {
        // Show loading indicator while fetching history
        if (provider.isLoadingHistory) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Show error state with retry button if history load failed
        if (provider.historyLoadFailed) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Gagal Memuat Riwayat',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.errorMessage ?? 'Terjadi kesalahan',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => provider.loadHistory(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat Ulang'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Show empty state when no messages
        if (provider.messages.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Belum Ada Percakapan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tanyakan tentang obat dan kesehatan Anda',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Auto-scroll to bottom when new message added
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });

        // Render message list
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: provider.messages.length,
          itemBuilder: (context, index) {
            final message = provider.messages[index];

            // Render processing indicator for processing messages
            if (message.isProcessing) {
              return ProcessingIndicator(text: message.text);
            }

            // Render error message bubble for error messages (safety concern + starts with ❌)
            if (message.hasSafetyConcern && message.text.startsWith('❌')) {
              return ErrorMessageBubble(
                message: message.text,
                timestamp: message.timestamp,
              );
            }

            // Render message bubble for regular messages
            return MessageBubble(
              message: message,
              onSuggestionTap: (suggestion) {
                provider.sendMessage(suggestion);
              },
            );
          },
        );
      },
    );
  }
}
