import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/providers/consultation_provider.dart';
import 'package:pulangsehatprototype/models/chat_message.dart';

// Mock socket for testing
class MockSocket {
  final Map<String, List<Function>> _listeners = {};
  final List<Map<String, dynamic>> _emittedEvents = [];

  void on(String event, Function callback) {
    _listeners.putIfAbsent(event, () => []);
    _listeners[event]!.add(callback);
  }

  void off(String event) {
    _listeners.remove(event);
  }

  void emit(String event, dynamic data) {
    _emittedEvents.add({'event': event, 'data': data});
  }

  // Helper to trigger events for testing
  void triggerEvent(String event, dynamic data) {
    if (_listeners.containsKey(event)) {
      for (var callback in _listeners[event]!) {
        callback(data);
      }
    }
  }

  List<Map<String, dynamic>> get emittedEvents => _emittedEvents;

  void clearEmittedEvents() {
    _emittedEvents.clear();
  }
}

void main() {
  group('ConsultationProvider', () {
    late ConsultationProvider provider;
    late MockSocket mockSocket;

    setUp(() {
      provider = ConsultationProvider();
      mockSocket = MockSocket();
      provider.initialize(mockSocket);
    });

    tearDown(() {
      provider.dispose();
    });

    test('should initialize with empty state', () {
      expect(provider.messages, isEmpty);
      expect(provider.isLoadingHistory, false);
      expect(provider.isConnected, true);
      expect(provider.errorMessage, null);
    });

    test('should setup WebSocket listeners on initialize', () {
      expect(mockSocket._listeners.containsKey('consultation:processing'), true);
      expect(mockSocket._listeners.containsKey('consultation:response'), true);
      expect(mockSocket._listeners.containsKey('consultation:error'), true);
      expect(mockSocket._listeners.containsKey('consultation:history'), true);
      expect(mockSocket._listeners.containsKey('connect'), true);
      expect(mockSocket._listeners.containsKey('disconnect'), true);
    });

    group('sendMessage', () {
      test('should add user message to UI immediately', () {
        provider.sendMessage('Test message');

        expect(provider.messages.length, 1);
        expect(provider.messages[0].text, 'Test message');
        expect(provider.messages[0].isUser, true);
      });

      test('should emit consultation:send event', () {
        provider.sendMessage('Test message');

        expect(mockSocket.emittedEvents.length, 1);
        expect(mockSocket.emittedEvents[0]['event'], 'consultation:send');
        expect(mockSocket.emittedEvents[0]['data']['message'], 'Test message');
      });

      test('should handle null socket gracefully', () {
        final providerWithoutSocket = ConsultationProvider();
        providerWithoutSocket.sendMessage('Test');

        expect(providerWithoutSocket.errorMessage, 'Koneksi tidak tersedia');
      });
    });

    group('loadHistory', () {
      test('should set loading state', () {
        provider.loadHistory();

        expect(provider.isLoadingHistory, true);
      });

      test('should emit consultation:history event', () {
        provider.loadHistory(limit: 50);

        expect(mockSocket.emittedEvents.length, 1);
        expect(mockSocket.emittedEvents[0]['event'], 'consultation:history');
        expect(mockSocket.emittedEvents[0]['data']['limit'], 50);
      });

      test('should use default limit of 50', () {
        provider.loadHistory();

        expect(mockSocket.emittedEvents[0]['data']['limit'], 50);
      });
    });

    group('_handleProcessing', () {
      test('should add processing indicator message', () {
        mockSocket.triggerEvent('consultation:processing', {
          'messageId': 'processing_123',
          'text': 'Memeriksa interaksi obat...',
          'timestamp': '2024-01-15T10:30:00.000Z',
        });

        expect(provider.messages.length, 1);
        expect(provider.messages[0].isProcessing, true);
        expect(provider.messages[0].text, 'Memeriksa interaksi obat...');
      });
    });

    group('_handleResponse', () {
      test('should remove processing indicator and add AI response', () {
        // First add processing indicator with specific ID
        final processingId = 'processing_123';
        provider.addMessageForTesting(ChatMessage(
          id: processingId,
          text: 'Processing...',
          isUser: false,
          timestamp: DateTime.now(),
          isProcessing: true,
        ));

        expect(provider.messages.length, 1);
        expect(provider.messages[0].isProcessing, true);

        // Then receive response
        mockSocket.triggerEvent('consultation:response', {
          'id': 'msg_456',
          'text': 'Sebaiknya hindari durian',
          'timestamp': '2024-01-15T10:30:03.500Z',
          'hasSafetyConcern': true,
          'suggestions': ['Coba pepaya'],
          'processingMessageId': processingId,
        });

        expect(provider.messages.length, 1);
        expect(provider.messages[0].isProcessing, false);
        expect(provider.messages[0].text, 'Sebaiknya hindari durian');
        expect(provider.messages[0].hasSafetyConcern, true);
        expect(provider.messages[0].suggestions, ['Coba pepaya']);
      });

      test('should remove any processing indicator if processingMessageId is null',
          () {
        // Add processing indicator
        provider.addMessageForTesting(ChatMessage(
          id: 'processing_123',
          text: 'Processing...',
          isUser: false,
          timestamp: DateTime.now(),
          isProcessing: true,
        ));

        // Receive response without processingMessageId
        mockSocket.triggerEvent('consultation:response', {
          'id': 'msg_456',
          'text': 'Response',
          'timestamp': '2024-01-15T10:30:03.500Z',
          'hasSafetyConcern': false,
        });

        expect(provider.messages.length, 1);
        expect(provider.messages[0].isProcessing, false);
      });
    });

    group('_handleError', () {
      test('should remove processing indicator and set error message', () async {
        // Create a new provider for this test to avoid dispose issues
        final testProvider = ConsultationProvider();
        final testSocket = MockSocket();
        testProvider.initialize(testSocket);
        
        // Add processing indicator with specific ID
        final processingId = 'processing_123';
        testProvider.addMessageForTesting(ChatMessage(
          id: processingId,
          text: 'Processing...',
          isUser: false,
          timestamp: DateTime.now(),
          isProcessing: true,
        ));

        // Trigger error
        testSocket.triggerEvent('consultation:error', {
          'code': 'AI_SERVICE_UNAVAILABLE',
          'message': 'Maaf, layanan AI sedang sibuk',
          'timestamp': '2024-01-15T10:30:02.000Z',
          'processingMessageId': processingId,
        });

        expect(testProvider.messages.isEmpty, true);
        expect(testProvider.errorMessage, 'Maaf, layanan AI sedang sibuk');
        
        // Wait for the error clearing timer to complete before disposing
        await Future.delayed(const Duration(seconds: 6));
        
        // Dispose after async operations complete
        testProvider.dispose();
      }, timeout: const Timeout(Duration(seconds: 10)));

      test('should clear error message after 5 seconds', () async {
        // Create a new provider for this test to avoid dispose issues
        final testProvider = ConsultationProvider();
        final testSocket = MockSocket();
        testProvider.initialize(testSocket);

        testSocket.triggerEvent('consultation:error', {
          'code': 'INTERNAL_ERROR',
          'message': 'Terjadi kesalahan',
          'timestamp': '2024-01-15T10:30:02.000Z',
        });

        expect(testProvider.errorMessage, 'Terjadi kesalahan');

        // Wait for error to clear (add a bit more time for safety)
        await Future.delayed(const Duration(seconds: 6));

        expect(testProvider.errorMessage, null);

        // Dispose after async operations complete
        testProvider.dispose();
      }, timeout: const Timeout(Duration(seconds: 10)));
    });

    group('_handleHistory', () {
      test('should populate messages from history', () {
        mockSocket.triggerEvent('consultation:history', {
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
        });

        expect(provider.messages.length, 2);
        expect(provider.messages[0].text, 'Question 1');
        expect(provider.messages[0].isUser, true);
        expect(provider.messages[1].text, 'Answer 1');
        expect(provider.messages[1].isUser, false);
        expect(provider.isLoadingHistory, false);
      });

      test('should clear loading state', () {
        provider.loadHistory();
        expect(provider.isLoadingHistory, true);

        mockSocket.triggerEvent('consultation:history', {
          'messages': [],
        });

        expect(provider.isLoadingHistory, false);
      });
    });

    group('connection status', () {
      test('should update connection status on connect', () {
        // Trigger disconnect first
        mockSocket.triggerEvent('disconnect', null);
        expect(provider.isConnected, false);

        // Then connect
        mockSocket.triggerEvent('connect', null);

        expect(provider.isConnected, true);
      });

      test('should update connection status on disconnect', () {
        mockSocket.triggerEvent('disconnect', null);

        expect(provider.isConnected, false);
      });
    });

    group('clearError', () {
      test('should clear error message', () {
        mockSocket.triggerEvent('consultation:error', {
          'code': 'INTERNAL_ERROR',
          'message': 'Error',
          'timestamp': '2024-01-15T10:30:02.000Z',
        });

        expect(provider.errorMessage, 'Error');

        provider.clearError();

        expect(provider.errorMessage, null);
      });
    });

    group('dispose', () {
      test('should remove all event listeners', () {
        // Create a new provider and socket for this test
        final testProvider = ConsultationProvider();
        final testSocket = MockSocket();
        testProvider.initialize(testSocket);

        expect(testSocket._listeners.containsKey('consultation:processing'),
            true);

        testProvider.dispose();

        expect(testSocket._listeners.containsKey('consultation:processing'),
            false);
        expect(testSocket._listeners.containsKey('consultation:response'),
            false);
        expect(testSocket._listeners.containsKey('consultation:error'), false);
        expect(testSocket._listeners.containsKey('consultation:history'),
            false);
        expect(testSocket._listeners.containsKey('connect'), false);
        expect(testSocket._listeners.containsKey('disconnect'), false);
      });
    });
  });
}
