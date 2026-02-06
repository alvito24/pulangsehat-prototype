import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/consultation_provider.dart';

/// Widget for consultation message input
/// 
/// Features:
/// - Multi-line text input
/// - Character counter (shows when approaching limit)
/// - Client-side validation (max 2000 chars, non-empty)
/// - Send button (disabled when invalid)
/// - Enter key submission
class ConsultationInput extends StatefulWidget {
  const ConsultationInput({Key? key}) : super(key: key);

  @override
  State<ConsultationInput> createState() => _ConsultationInputState();
}

class _ConsultationInputState extends State<ConsultationInput> {
  final TextEditingController _controller = TextEditingController();
  final int _maxLength = 2000;
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_validateInput);
  }

  void _validateInput() {
    final text = _controller.text.trim();
    setState(() {
      _isValid = text.isNotEmpty && text.length <= _maxLength;
    });
  }

  void _sendMessage() {
    if (!_isValid) return;

    final text = _controller.text.trim();
    context.read<ConsultationProvider>().sendMessage(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final charCount = _controller.text.length;
    final isOverLimit = charCount > _maxLength;
    final showCounter = charCount > _maxLength * 0.8;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Character counter (shown when approaching limit)
            if (showCounter)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '$charCount / $_maxLength karakter',
                  style: TextStyle(
                    fontSize: 12,
                    color: isOverLimit ? Colors.red : Colors.grey[600],
                  ),
                ),
              ),

            // Input field and send button
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    maxLength: _maxLength,
                    decoration: InputDecoration(
                      hintText: 'Tanyakan tentang obat Anda...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: isOverLimit ? Colors.red : Colors.grey,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: isOverLimit ? Colors.red : Colors.grey,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: isOverLimit
                              ? Colors.red
                              : Theme.of(context).primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      counterText: '', // Hide default counter
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _isValid ? _sendMessage : null,
                  color: Theme.of(context).primaryColor,
                  disabledColor: Colors.grey[400],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
