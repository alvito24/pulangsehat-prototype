import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/widgets/message_bubble.dart';
import 'package:pulangsehatprototype/widgets/suggestion_chip.dart';
import 'package:pulangsehatprototype/models/chat_message.dart';

void main() {
  group('MessageBubble', () {
    Widget createTestWidget(ChatMessage message) {
      return MaterialApp(
        home: Scaffold(
          body: MessageBubble(
            message: message,
            onSuggestionTap: (_) {},
          ),
        ),
      );
    }

    testWidgets('should render user message with correct styling',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'User message',
        isUser: true,
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(createTestWidget(message));

      expect(find.text('User message'), findsOneWidget);
      
      // User messages should be aligned right
      final align = tester.widget<Align>(find.byType(Align));
      expect(align.alignment, Alignment.centerRight);
    });

    testWidgets('should render AI message with correct styling',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'AI response',
        isUser: false,
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(createTestWidget(message));

      expect(find.text('AI response'), findsOneWidget);
      
      // AI messages should be aligned left
      final align = tester.widget<Align>(find.byType(Align));
      expect(align.alignment, Alignment.centerLeft);
    });

    testWidgets('should display safety concern warning',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'Safety warning message',
        isUser: false,
        timestamp: DateTime.now(),
        hasSafetyConcern: true,
      );

      await tester.pumpWidget(createTestWidget(message));

      // Should show warning icon
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      
      // Should show safety label
      expect(find.text('Perhatian Keamanan'), findsOneWidget);
      
      // Should show message text
      expect(find.text('Safety warning message'), findsOneWidget);
    });

    testWidgets('should display suggestion chips',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'Message with suggestions',
        isUser: false,
        timestamp: DateTime.now(),
        suggestions: ['Suggestion 1', 'Suggestion 2', 'Suggestion 3'],
      );

      await tester.pumpWidget(createTestWidget(message));

      // Should render suggestion chips
      expect(find.byType(SuggestionChip), findsNWidgets(3));
      expect(find.text('Suggestion 1'), findsOneWidget);
      expect(find.text('Suggestion 2'), findsOneWidget);
      expect(find.text('Suggestion 3'), findsOneWidget);
    });

    testWidgets('should call onSuggestionTap when chip is tapped',
        (WidgetTester tester) async {
      String? tappedSuggestion;
      
      final message = ChatMessage(
        id: 'msg1',
        text: 'Message',
        isUser: false,
        timestamp: DateTime.now(),
        suggestions: ['Test suggestion'],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageBubble(
              message: message,
              onSuggestionTap: (suggestion) {
                tappedSuggestion = suggestion;
              },
            ),
          ),
        ),
      );

      // Tap the suggestion chip
      await tester.tap(find.byType(SuggestionChip));
      await tester.pump();

      expect(tappedSuggestion, 'Test suggestion');
    });

    testWidgets('should format timestamp correctly',
        (WidgetTester tester) async {
      final now = DateTime.now();
      final message = ChatMessage(
        id: 'msg1',
        text: 'Message',
        isUser: true,
        timestamp: now.subtract(const Duration(minutes: 5)),
      );

      await tester.pumpWidget(createTestWidget(message));

      // Should show relative time
      expect(find.textContaining('menit lalu'), findsOneWidget);
    });

    testWidgets('should show "Baru saja" for recent messages',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'Message',
        isUser: true,
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(createTestWidget(message));

      expect(find.text('Baru saja'), findsOneWidget);
    });

    testWidgets('should not show safety warning for normal messages',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'Normal message',
        isUser: false,
        timestamp: DateTime.now(),
        hasSafetyConcern: false,
      );

      await tester.pumpWidget(createTestWidget(message));

      // Should not show warning icon
      expect(find.byIcon(Icons.warning_amber), findsNothing);
      expect(find.text('Perhatian Keamanan'), findsNothing);
    });

    testWidgets('should not show suggestions when list is empty',
        (WidgetTester tester) async {
      final message = ChatMessage(
        id: 'msg1',
        text: 'Message',
        isUser: false,
        timestamp: DateTime.now(),
        suggestions: [],
      );

      await tester.pumpWidget(createTestWidget(message));

      expect(find.byType(SuggestionChip), findsNothing);
    });
  });
}
