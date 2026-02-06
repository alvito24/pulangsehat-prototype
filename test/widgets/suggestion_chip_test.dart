import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/widgets/suggestion_chip.dart';

void main() {
  group('SuggestionChip', () {
    testWidgets('should render with label', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuggestionChip(
              label: 'Test suggestion',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Test suggestion'), findsOneWidget);
    });

    testWidgets('should display lightbulb icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuggestionChip(
              label: 'Test',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
    });

    testWidgets('should call onTap when tapped', (WidgetTester tester) async {
      bool wasTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuggestionChip(
              label: 'Test',
              onTap: () {
                wasTapped = true;
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SuggestionChip));
      await tester.pump();

      expect(wasTapped, true);
    });

    testWidgets('should have blue color scheme', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuggestionChip(
              label: 'Test',
              onTap: () {},
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(SuggestionChip),
          matching: find.byType(Container),
        ),
      );

      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, Colors.blue[50]);
    });

    testWidgets('should have InkWell for visual feedback',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuggestionChip(
              label: 'Test',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.byType(InkWell), findsOneWidget);
    });
  });
}
