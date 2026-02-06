import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulangsehatprototype/widgets/connection_status_banner.dart';

void main() {
  group('ConnectionStatusBanner', () {
    testWidgets('should render with disconnection message',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      expect(
        find.text('Koneksi terputus. Mencoba menyambung kembali...'),
        findsOneWidget,
      );
    });

    testWidgets('should display wifi off icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    });

    testWidgets('should have retry button', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('should show snackbar when retry button is tapped',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      // Tap retry button
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      // Should show snackbar
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Mencoba menyambung kembali...'), findsOneWidget);
    });

    testWidgets('should have orange color scheme',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.byType(Container).first,
      );

      expect(container.color, Colors.orange[100]);
    });

    testWidgets('should span full width', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ConnectionStatusBanner(),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.byType(Container).first,
      );

      expect(container.constraints?.maxWidth, double.infinity);
    });
  });
}
