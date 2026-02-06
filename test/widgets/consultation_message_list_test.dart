import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pulangsehatprototype/widgets/consultation_message_list.dart';
import 'package:pulangsehatprototype/providers/consultation_provider.dart';
import 'package:pulangsehatprototype/models/chat_message.dart';
import 'package:pulangsehatprototype/widgets/message_bubble.dart';
import 'package:pulangsehatprototype/widgets/processing_indicator.dart';

// Mock socket for testing
class MockSocket {
  final Map<String, List<Function>> _listeners = {};

  void on(String event, Function callback) {
    _listeners.putIfAbsent(event, () => []);
    _listeners[event]!.add(callback);
  }

  void off(String event) {
    _listeners.remove(event);
  }

  void emit(String event, dynamic data) {
    // Mock emit
  }
}

void main() {
  group('ConsultationMessageList', () {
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

    Widget createTestWidget() {
      return MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider<ConsultationProvider>.value(
            value: provider,
            child: const ConsultationMessageList(),
          ),
        ),
      );
    }

    testWidgets('should display empty state when no messages',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());

      expect(
        find.text('Tanyakan tentang obat dan kesehatan Anda'),
        findsOneWidget,
      );
    });

    testWidgets('should display loading indicator while loading history',
        (WidgetTester tester) async {
      // Set loading state
      provider.loadHistory();

      await tester.pumpWidget(createTestWidget());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('should render messages', (WidgetTester tester) async {
      // Add test messages
      provider.addMessageForTesting(ChatMessage(
        id: 'msg1',
        text: 'Test message 1',
        isUser: true,
        timestamp: DateTime.now(),
      ));
      provider.addMessageForTesting(ChatMessage(
        id: 'msg2',
        text: 'Test message 2',
        isUser: false,
        timestamp: DateTime.now(),
      ));

      await tester.pumpWidget(createTestWidget());

      // Should render MessageBubble widgets
      expect(find.byType(MessageBubble), findsNWidgets(2));
    });

    testWidgets('should render processing indicator for processing messages',
        (WidgetTester tester) async {
      // Add processing message
      provider.addMessageForTesting(ChatMessage(
        id: 'processing1',
        text: 'Memproses...',
        isUser: false,
        timestamp: DateTime.now(),
        isProcessing: true,
      ));

      await tester.pumpWidget(createTestWidget());

      // Should render ProcessingIndicator
      expect(find.byType(ProcessingIndicator), findsOneWidget);
      expect(find.text('Memproses...'), findsOneWidget);
    });

    testWidgets('should render mixed message types',
        (WidgetTester tester) async {
      // Add mixed messages
      provider.addMessageForTesting(ChatMessage(
        id: 'msg1',
        text: 'User message',
        isUser: true,
        timestamp: DateTime.now(),
      ));
      provider.addMessageForTesting(ChatMessage(
        id: 'processing1',
        text: 'Processing...',
        isUser: false,
        timestamp: DateTime.now(),
        isProcessing: true,
      ));
      provider.addMessageForTesting(ChatMessage(
        id: 'msg2',
        text: 'AI response',
        isUser: false,
        timestamp: DateTime.now(),
      ));

      await tester.pumpWidget(createTestWidget());

      // Should render both types
      expect(find.byType(MessageBubble), findsNWidgets(2));
      expect(find.byType(ProcessingIndicator), findsOneWidget);
    });

    testWidgets('should use ListView.builder for efficient rendering',
        (WidgetTester tester) async {
      // Add messages
      provider.addMessageForTesting(ChatMessage(
        id: 'msg1',
        text: 'Message 1',
        isUser: true,
        timestamp: DateTime.now(),
      ));

      await tester.pumpWidget(createTestWidget());

      // Verify ListView.builder is used
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('should have scroll controller', (WidgetTester tester) async {
      // Add multiple messages to enable scrolling
      for (int i = 0; i < 20; i++) {
        provider.addMessageForTesting(ChatMessage(
          id: 'msg$i',
          text: 'Message $i',
          isUser: i % 2 == 0,
          timestamp: DateTime.now(),
        ));
      }

      await tester.pumpWidget(createTestWidget());

      // Verify ListView has a scroll controller
      final listView = tester.widget<ListView>(find.byType(ListView));
      expect(listView.controller, isNotNull);
    });
  });
}
