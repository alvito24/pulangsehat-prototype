import 'consultation_types.dart';

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  
  // Consultation-specific fields
  final bool isProcessing;
  final bool hasSafetyConcern;
  final List<String>? suggestions;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isProcessing = false,
    this.hasSafetyConcern = false,
    this.suggestions,
  });
  
  // Factory for processing indicator
  factory ChatMessage.processingIndicator(String text) {
    return ChatMessage(
      id: 'processing_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      isUser: false,
      timestamp: DateTime.now(),
      isProcessing: true,
    );
  }
  
  // Factory from consultation response
  factory ChatMessage.fromConsultationResponse(
      ConsultationMessageResponse response) {
    return ChatMessage(
      id: response.id,
      text: response.text,
      isUser: false,
      timestamp: response.timestamp,
      hasSafetyConcern: response.hasSafetyConcern,
      suggestions: response.suggestions,
    );
  }
  
  // Factory from history message
  factory ChatMessage.fromHistoryMessage(ConsultationHistoryMessage history) {
    return ChatMessage(
      id: history.id,
      text: history.content,
      isUser: history.sender == MessageSender.patient,
      timestamp: history.timestamp,
      hasSafetyConcern: history.hasSafetyConcern ?? false,
      suggestions: history.suggestions,
    );
  }
}
