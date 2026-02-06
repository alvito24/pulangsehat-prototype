import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/widgets/processing_indicator.dart';

void main() {
  group('ProcessingIndicator', () {
    testWidgets('should render with text', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProcessingIndicator(text: 'Processing...'),
          ),
        ),
      );

      expect(find.text('Processing...'), findsOneWidget);
    });

    testWidgets('should display circular progress indicator',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProcessingIndicator(text: 'Loading'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('should have italic gray text style',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProcessingIndicator(text: 'Processing'),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.text('Processing'));
      expect(textWidget.style?.fontStyle, FontStyle.italic);
      expect(textWidget.style?.color, Colors.grey[600]);
    });

    testWidgets('should have proper layout', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProcessingIndicator(text: 'Test'),
          ),
        ),
      );

      // Should have Row layout
      expect(find.byType(Row), findsOneWidget);
      
      // Should have padding
      expect(find.byType(Padding), findsOneWidget);
    });
  });
}
