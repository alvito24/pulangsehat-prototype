import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/models/chat_message.dart';
import 'package:pulangsehatprototype/models/consultation_types.dart';

void main() {
  group('ChatMessage', () {
    test('should create basic message with default values', () {
      final message = ChatMessage(
        id: 'msg_123',
        text: 'Test message',
        isUser: true,
        timestamp: DateTime.now(),
      );

      expect(message.id, 'msg_123');
      expect(message.text, 'Test message');
      expect(message.isUser, true);
      expect(message.isProcessing, false);
      expect(message.hasSafetyConcern, false);
      expect(message.suggestions, null);
    });

    test('should create message with consultation fields', () {
      final message = ChatMessage(
        id: 'msg_456',
        text: 'AI response',
        isUser: false,
        timestamp: DateTime.now(),
        hasSafetyConcern: true,
        suggestions: ['Suggestion 1', 'Suggestion 2'],
      );

      expect(message.hasSafetyConcern, true);
      expect(message.suggestions, ['Suggestion 1', 'Suggestion 2']);
      expect(message.isProcessing, false);
    });
  });

  group('ChatMessage.processingIndicator', () {
    test('should create processing indicator with correct defaults', () {
      final message = ChatMessage.processingIndicator('Processing...');

      expect(message.text, 'Processing...');
      expect(message.isUser, false);
      expect(message.isProcessing, true);
      expect(message.hasSafetyConcern, false);
      expect(message.suggestions, null);
    });

    test('should generate unique ID based on timestamp', () async {
      final message1 = ChatMessage.processingIndicator('Test 1');
      // Small delay to ensure different timestamp
      await Future.delayed(Duration(milliseconds: 1));
      final message2 = ChatMessage.processingIndicator('Test 2');

      expect(message1.id, isNot(equals(message2.id)));
      expect(message1.id, startsWith('processing_'));
      expect(message2.id, startsWith('processing_'));
    });

    test('should set timestamp to current time', () {
      final before = DateTime.now();
      final message = ChatMessage.processingIndicator('Processing...');
      final after = DateTime.now();

      expect(message.timestamp.isAfter(before.subtract(Duration(seconds: 1))),
          true);
      expect(message.timestamp.isBefore(after.add(Duration(seconds: 1))), true);
    });
  });

  group('ChatMessage.fromConsultationResponse', () {
    test('should convert response without safety concern', () {
      final response = ConsultationMessageResponse(
        id: 'msg_123',
        text: 'Aman untuk dikonsumsi',
        timestamp: DateTime.parse('2024-01-15T10:30:00.000Z'),
        hasSafetyConcern: false,
      );

      final message = ChatMessage.fromConsultationResponse(response);

      expect(message.id, 'msg_123');
      expect(message.text, 'Aman untuk dikonsumsi');
      expect(message.isUser, false);
      expect(message.timestamp, DateTime.parse('2024-01-15T10:30:00.000Z'));
      expect(message.hasSafetyConcern, false);
      expect(message.suggestions, null);
      expect(message.isProcessing, false);
    });

    test('should convert response with safety concern and suggestions', () {
      final response = ConsultationMessageResponse(
        id: 'msg_456',
        text: 'Sebaiknya hindari durian',
        timestamp: DateTime.parse('2024-01-15T10:30:03.500Z'),
        hasSafetyConcern: true,
        suggestions: ['Coba pepaya', 'Mau saya carikan resep?'],
      );

      final message = ChatMessage.fromConsultationResponse(response);

      expect(message.id, 'msg_456');
      expect(message.text, 'Sebaiknya hindari durian');
      expect(message.hasSafetyConcern, true);
      expect(message.suggestions, ['Coba pepaya', 'Mau saya carikan resep?']);
      expect(message.isUser, false);
    });

    test('should handle empty suggestions list', () {
      final response = ConsultationMessageResponse(
        id: 'msg_789',
        text: 'Response text',
        timestamp: DateTime.now(),
        hasSafetyConcern: false,
        suggestions: [],
      );

      final message = ChatMessage.fromConsultationResponse(response);

      expect(message.suggestions, []);
    });
  });

  group('ChatMessage.fromHistoryMessage', () {
    test('should convert patient history message', () {
      final history = ConsultationHistoryMessage(
        id: 'msg_123',
        sender: MessageSender.patient,
        content: 'Boleh makan durian?',
        timestamp: DateTime.parse('2024-01-15T10:30:00.000Z'),
      );

      final message = ChatMessage.fromHistoryMessage(history);

      expect(message.id, 'msg_123');
      expect(message.text, 'Boleh makan durian?');
      expect(message.isUser, true);
      expect(message.timestamp, DateTime.parse('2024-01-15T10:30:00.000Z'));
      expect(message.hasSafetyConcern, false);
      expect(message.suggestions, null);
    });

    test('should convert AI assistant history message', () {
      final history = ConsultationHistoryMessage(
        id: 'msg_456',
        sender: MessageSender.aiAssistant,
        content: 'Sebaiknya hindari ya Pak',
        timestamp: DateTime.parse('2024-01-15T10:30:03.500Z'),
        hasSafetyConcern: true,
        suggestions: ['Coba pepaya'],
      );

      final message = ChatMessage.fromHistoryMessage(history);

      expect(message.id, 'msg_456');
      expect(message.text, 'Sebaiknya hindari ya Pak');
      expect(message.isUser, false);
      expect(message.hasSafetyConcern, true);
      expect(message.suggestions, ['Coba pepaya']);
    });

    test('should convert system history message', () {
      final history = ConsultationHistoryMessage(
        id: 'msg_789',
        sender: MessageSender.system,
        content: 'System message',
        timestamp: DateTime.now(),
      );

      final message = ChatMessage.fromHistoryMessage(history);

      expect(message.isUser, false);
      expect(message.hasSafetyConcern, false);
    });

    test('should handle null hasSafetyConcern as false', () {
      final history = ConsultationHistoryMessage(
        id: 'msg_999',
        sender: MessageSender.aiAssistant,
        content: 'Response',
        timestamp: DateTime.now(),
        hasSafetyConcern: null,
      );

      final message = ChatMessage.fromHistoryMessage(history);

      expect(message.hasSafetyConcern, false);
    });

    test('should handle null suggestions', () {
      final history = ConsultationHistoryMessage(
        id: 'msg_888',
        sender: MessageSender.aiAssistant,
        content: 'Response',
        timestamp: DateTime.now(),
        suggestions: null,
      );

      final message = ChatMessage.fromHistoryMessage(history);

      expect(message.suggestions, null);
    });
  });

  group('Field defaults', () {
    test('isProcessing should default to false', () {
      final message = ChatMessage(
        id: 'test',
        text: 'test',
        isUser: true,
        timestamp: DateTime.now(),
      );

      expect(message.isProcessing, false);
    });

    test('hasSafetyConcern should default to false', () {
      final message = ChatMessage(
        id: 'test',
        text: 'test',
        isUser: true,
        timestamp: DateTime.now(),
      );

      expect(message.hasSafetyConcern, false);
    });

    test('suggestions should default to null', () {
      final message = ChatMessage(
        id: 'test',
        text: 'test',
        isUser: true,
        timestamp: DateTime.now(),
      );

      expect(message.suggestions, null);
    });
  });
}
