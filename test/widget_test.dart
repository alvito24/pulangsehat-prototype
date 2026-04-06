import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/main.dart';
import 'package:pulangsehatprototype/screens/onboarding/splash.dart';

void main() {
  testWidgets('PulangSehat app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PulangSehatApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(GetStartedScreen), findsOneWidget);
  });
}
