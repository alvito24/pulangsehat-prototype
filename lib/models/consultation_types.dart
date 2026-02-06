// Dart type definitions for Medical Consultation WebSocket API
// These models match the backend TypeScript interfaces

/// Enum for message sender types
enum MessageSender {
  patient,
  aiAssistant,
  system;

  static MessageSender fromString(String value) {
    switch (value) {
      case 'patient':
        return MessageSender.patient;
      case 'ai_assistant':
        return MessageSender.aiAssistant;
      case 'system':
        return MessageSender.system;
      default:
        return MessageSender.system;
    }
  }

  String toBackendString() {
    switch (this) {
      case MessageSender.patient:
        return 'patient';
      case MessageSender.aiAssistant:
        return 'ai_assistant';
      case MessageSender.system:
        return 'system';
    }
  }
}

/// Enum for consultation error codes
enum ConsultationErrorCode {
  authRequired,
  profileNotFound,
  messageTooLong,
  messageEmpty,
  aiServiceUnavailable,
  rateLimitExceeded,
  internalError;

  static ConsultationErrorCode fromString(String code) {
    switch (code) {
      case 'AUTH_REQUIRED':
        return ConsultationErrorCode.authRequired;
      case 'PROFILE_NOT_FOUND':
        return ConsultationErrorCode.profileNotFound;
      case 'MESSAGE_TOO_LONG':
        return ConsultationErrorCode.messageTooLong;
      case 'MESSAGE_EMPTY':
        return ConsultationErrorCode.messageEmpty;
      case 'AI_SERVICE_UNAVAILABLE':
        return ConsultationErrorCode.aiServiceUnavailable;
      case 'RATE_LIMIT_EXCEEDED':
        return ConsultationErrorCode.rateLimitExceeded;
      default:
        return ConsultationErrorCode.internalError;
    }
  }
}

/// Request model for sending consultation messages
class ConsultationSendRequest {
  final String message;

  ConsultationSendRequest({required this.message});

  Map<String, dynamic> toJson() => {'message': message};
}

/// Request model for fetching consultation history
class ConsultationHistoryRequest {
  final int? limit;

  ConsultationHistoryRequest({this.limit});

  Map<String, dynamic> toJson() => {
        if (limit != null) 'limit': limit,
      };
}

/// Response model for processing indicator
class ConsultationProcessingResponse {
  final String messageId;
  final String text;
  final DateTime timestamp;

  ConsultationProcessingResponse({
    required this.messageId,
    required this.text,
    required this.timestamp,
  });

  factory ConsultationProcessingResponse.fromJson(Map<String, dynamic> json) {
    return ConsultationProcessingResponse(
      messageId: json['messageId'] as String,
      text: json['text'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Response model for AI consultation messages
class ConsultationMessageResponse {
  final String id;
  final String text;
  final DateTime timestamp;
  final bool hasSafetyConcern;
  final List<String>? suggestions;
  final String? processingMessageId;

  ConsultationMessageResponse({
    required this.id,
    required this.text,
    required this.timestamp,
    required this.hasSafetyConcern,
    this.suggestions,
    this.processingMessageId,
  });

  factory ConsultationMessageResponse.fromJson(Map<String, dynamic> json) {
    return ConsultationMessageResponse(
      id: json['id'] as String,
      text: json['text'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      hasSafetyConcern: json['hasSafetyConcern'] as bool,
      suggestions: (json['suggestions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      processingMessageId: json['processingMessageId'] as String?,
    );
  }
}

/// Response model for consultation errors
class ConsultationErrorResponse {
  final ConsultationErrorCode code;
  final String message;
  final DateTime timestamp;
  final String? processingMessageId;

  ConsultationErrorResponse({
    required this.code,
    required this.message,
    required this.timestamp,
    this.processingMessageId,
  });

  factory ConsultationErrorResponse.fromJson(Map<String, dynamic> json) {
    return ConsultationErrorResponse(
      code: ConsultationErrorCode.fromString(json['code'] as String),
      message: json['message'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      processingMessageId: json['processingMessageId'] as String?,
    );
  }
}

/// Model for individual messages in consultation history
class ConsultationHistoryMessage {
  final String id;
  final MessageSender sender;
  final String content;
  final DateTime timestamp;
  final bool? hasSafetyConcern;
  final List<String>? suggestions;

  ConsultationHistoryMessage({
    required this.id,
    required this.sender,
    required this.content,
    required this.timestamp,
    this.hasSafetyConcern,
    this.suggestions,
  });

  factory ConsultationHistoryMessage.fromJson(Map<String, dynamic> json) {
    return ConsultationHistoryMessage(
      id: json['id'] as String,
      sender: MessageSender.fromString(json['sender'] as String),
      content: json['content'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      hasSafetyConcern: json['hasSafetyConcern'] as bool?,
      suggestions: (json['suggestions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );
  }
}

/// Response model for consultation history
class ConsultationHistoryResponse {
  final List<ConsultationHistoryMessage> messages;

  ConsultationHistoryResponse({required this.messages});

  factory ConsultationHistoryResponse.fromJson(Map<String, dynamic> json) {
    return ConsultationHistoryResponse(
      messages: (json['messages'] as List<dynamic>)
          .map((m) =>
              ConsultationHistoryMessage.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
}
