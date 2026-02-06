import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/models/consultation_types.dart';

void main() {
  group('MessageSender', () {
    test('fromString should parse patient correctly', () {
      expect(MessageSender.fromString('patient'), MessageSender.patient);
    });

    test('fromString should parse ai_assistant correctly', () {
      expect(
          MessageSender.fromString('ai_assistant'), MessageSender.aiAssistant);
    });

    test('fromString should parse system correctly', () {
      expect(MessageSender.fromString('system'), MessageSender.system);
    });

    test('fromString should default to system for unknown values', () {
      expect(MessageSender.fromString('unknown'), MessageSender.system);
    });

    test('toBackendString should convert patient correctly', () {
      expect(MessageSender.patient.toBackendString(), 'patient');
    });

    test('toBackendString should convert aiAssistant correctly', () {
      expect(MessageSender.aiAssistant.toBackendString(), 'ai_assistant');
    });

    test('toBackendString should convert system correctly', () {
      expect(MessageSender.system.toBackendString(), 'system');
    });
  });

  group('ConsultationErrorCode', () {
    test('fromString should parse AUTH_REQUIRED correctly', () {
      expect(ConsultationErrorCode.fromString('AUTH_REQUIRED'),
          ConsultationErrorCode.authRequired);
    });

    test('fromString should parse PROFILE_NOT_FOUND correctly', () {
      expect(ConsultationErrorCode.fromString('PROFILE_NOT_FOUND'),
          ConsultationErrorCode.profileNotFound);
    });

    test('fromString should parse MESSAGE_TOO_LONG correctly', () {
      expect(ConsultationErrorCode.fromString('MESSAGE_TOO_LONG'),
          ConsultationErrorCode.messageTooLong);
    });

    test('fromString should parse MESSAGE_EMPTY correctly', () {
      expect(ConsultationErrorCode.fromString('MESSAGE_EMPTY'),
          ConsultationErrorCode.messageEmpty);
    });

    test('fromString should parse AI_SERVICE_UNAVAILABLE correctly', () {
      expect(ConsultationErrorCode.fromString('AI_SERVICE_UNAVAILABLE'),
          ConsultationErrorCode.aiServiceUnavailable);
    });

    test('fromString should parse RATE_LIMIT_EXCEEDED correctly', () {
      expect(ConsultationErrorCode.fromString('RATE_LIMIT_EXCEEDED'),
          ConsultationErrorCode.rateLimitExceeded);
    });

    test('fromString should default to internalError for unknown codes', () {
      expect(ConsultationErrorCode.fromString('UNKNOWN_ERROR'),
          ConsultationErrorCode.internalError);
    });
  });

  group('ConsultationSendRequest', () {
    test('toJson should serialize message correctly', () {
      final request = ConsultationSendRequest(message: 'Test message');
      expect(request.toJson(), {'message': 'Test message'});
    });
  });

  group('ConsultationHistoryRequest', () {
    test('toJson should serialize limit when provided', () {
      final request = ConsultationHistoryRequest(limit: 50);
      expect(request.toJson(), {'limit': 50});
    });

    test('toJson should omit limit when null', () {
      final request = ConsultationHistoryRequest();
      expect(request.toJson(), {});
    });
  });

  group('ConsultationProcessingResponse', () {
    test('fromJson should deserialize correctly', () {
      final json = {
        'messageId': 'processing_123',
        'text': 'Memeriksa interaksi obat...',
        'timestamp': '2024-01-15T10:30:00.000Z',
      };

      final response = ConsultationProcessingResponse.fromJson(json);

      expect(response.messageId, 'processing_123');
      expect(response.text, 'Memeriksa interaksi obat...');
      expect(response.timestamp, DateTime.parse('2024-01-15T10:30:00.000Z'));
    });

    test('fromJson should handle ISO 8601 timestamps', () {
      final json = {
        'messageId': 'processing_456',
        'text': 'Processing...',
        'timestamp': '2024-12-31T23:59:59.999Z',
      };

      final response = ConsultationProcessingResponse.fromJson(json);

      expect(response.timestamp.year, 2024);
      expect(response.timestamp.month, 12);
      expect(response.timestamp.day, 31);
    });
  });

  group('ConsultationMessageResponse', () {
    test('fromJson should deserialize complete response', () {
      final json = {
        'id': 'msg_123',
        'text': 'Sebaiknya hindari durian',
        'timestamp': '2024-01-15T10:30:03.500Z',
        'hasSafetyConcern': true,
        'suggestions': ['Coba pepaya', 'Mau saya carikan resep?'],
        'processingMessageId': 'processing_123',
      };

      final response = ConsultationMessageResponse.fromJson(json);

      expect(response.id, 'msg_123');
      expect(response.text, 'Sebaiknya hindari durian');
      expect(response.timestamp, DateTime.parse('2024-01-15T10:30:03.500Z'));
      expect(response.hasSafetyConcern, true);
      expect(response.suggestions, ['Coba pepaya', 'Mau saya carikan resep?']);
      expect(response.processingMessageId, 'processing_123');
    });

    test('fromJson should handle null suggestions', () {
      final json = {
        'id': 'msg_456',
        'text': 'Aman untuk dikonsumsi',
        'timestamp': '2024-01-15T10:30:03.500Z',
        'hasSafetyConcern': false,
      };

      final response = ConsultationMessageResponse.fromJson(json);

      expect(response.suggestions, null);
      expect(response.processingMessageId, null);
    });

    test('fromJson should handle empty suggestions list', () {
      final json = {
        'id': 'msg_789',
        'text': 'Response text',
        'timestamp': '2024-01-15T10:30:03.500Z',
        'hasSafetyConcern': false,
        'suggestions': [],
      };

      final response = ConsultationMessageResponse.fromJson(json);

      expect(response.suggestions, []);
    });
  });

  group('ConsultationErrorResponse', () {
    test('fromJson should deserialize error response', () {
      final json = {
        'code': 'AI_SERVICE_UNAVAILABLE',
        'message': 'Maaf, layanan AI sedang sibuk',
        'timestamp': '2024-01-15T10:30:02.000Z',
        'processingMessageId': 'processing_123',
      };

      final response = ConsultationErrorResponse.fromJson(json);

      expect(response.code, ConsultationErrorCode.aiServiceUnavailable);
      expect(response.message, 'Maaf, layanan AI sedang sibuk');
      expect(response.timestamp, DateTime.parse('2024-01-15T10:30:02.000Z'));
      expect(response.processingMessageId, 'processing_123');
    });

    test('fromJson should handle null processingMessageId', () {
      final json = {
        'code': 'INTERNAL_ERROR',
        'message': 'Terjadi kesalahan',
        'timestamp': '2024-01-15T10:30:02.000Z',
      };

      final response = ConsultationErrorResponse.fromJson(json);

      expect(response.processingMessageId, null);
    });
  });

  group('ConsultationHistoryMessage', () {
    test('fromJson should deserialize patient message', () {
      final json = {
        'id': 'msg_123',
        'sender': 'patient',
        'content': 'Boleh makan durian?',
        'timestamp': '2024-01-15T10:30:00.000Z',
      };

      final message = ConsultationHistoryMessage.fromJson(json);

      expect(message.id, 'msg_123');
      expect(message.sender, MessageSender.patient);
      expect(message.content, 'Boleh makan durian?');
      expect(message.timestamp, DateTime.parse('2024-01-15T10:30:00.000Z'));
      expect(message.hasSafetyConcern, null);
      expect(message.suggestions, null);
    });

    test('fromJson should deserialize AI message with safety concern', () {
      final json = {
        'id': 'msg_456',
        'sender': 'ai_assistant',
        'content': 'Sebaiknya hindari ya Pak',
        'timestamp': '2024-01-15T10:30:03.500Z',
        'hasSafetyConcern': true,
        'suggestions': ['Coba pepaya'],
      };

      final message = ConsultationHistoryMessage.fromJson(json);

      expect(message.sender, MessageSender.aiAssistant);
      expect(message.hasSafetyConcern, true);
      expect(message.suggestions, ['Coba pepaya']);
    });
  });

  group('ConsultationHistoryResponse', () {
    test('fromJson should deserialize message list', () {
      final json = {
        'messages': [
          {
            'id': 'msg_1',
            'sender': 'patient',
            'content': 'Question 1',
            'timestamp': '2024-01-15T10:30:00.000Z',
          },
          {
            'id': 'msg_2',
            'sender': 'ai_assistant',
            'content': 'Answer 1',
            'timestamp': '2024-01-15T10:30:03.000Z',
            'hasSafetyConcern': false,
          },
        ],
      };

      final response = ConsultationHistoryResponse.fromJson(json);

      expect(response.messages.length, 2);
      expect(response.messages[0].id, 'msg_1');
      expect(response.messages[0].sender, MessageSender.patient);
      expect(response.messages[1].id, 'msg_2');
      expect(response.messages[1].sender, MessageSender.aiAssistant);
    });

    test('fromJson should handle empty message list', () {
      final json = {'messages': []};

      final response = ConsultationHistoryResponse.fromJson(json);

      expect(response.messages, []);
    });
  });

  group('JSON serialization round trip', () {
    test('ConsultationSendRequest should survive round trip', () {
      final original = ConsultationSendRequest(message: 'Test');
      final json = original.toJson();
      // Note: We don't have fromJson for request models as they're only sent
      expect(json['message'], 'Test');
    });

    test('ConsultationProcessingResponse should survive round trip', () {
      final json = {
        'messageId': 'test_id',
        'text': 'Test text',
        'timestamp': '2024-01-15T10:30:00.000Z',
      };

      final response = ConsultationProcessingResponse.fromJson(json);

      expect(response.messageId, json['messageId']);
      expect(response.text, json['text']);
      expect(response.timestamp.toIso8601String(), json['timestamp']);
    });
  });
}
