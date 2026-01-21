import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/main.dart';

void main() {
  testWidgets('PulangSehat app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PulangSehatApp());

    // Verify splash screen appears
    expect(find.text('PulangSehat'), findsOneWidget);
    expect(find.text('Your Recovery Buddy'), findsOneWidget);
  });
}
