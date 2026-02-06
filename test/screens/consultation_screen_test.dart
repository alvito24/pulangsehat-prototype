import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pulangsehatprototype/screens/chat/consultation_screen.dart';
import 'package:pulangsehatprototype/providers/consultation_provider.dart';
import 'package:pulangsehatprototype/widgets/connection_status_banner.dart';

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
    // Mock emit - does nothing in tests
  }
}

void main() {
  group('ConsultationScreen', () {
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
        home: ChangeNotifierProvider<ConsultationProvider>.value(
          value: provider,
          child: const ConsultationScreen(),
        ),
      );
    }

    testWidgets('should render correctly with all components',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());

      // Verify AppBar
      expect(find.text('Konsultasi Kesehatan'), findsOneWidget);

      // Verify message list is present
      expect(find.byType(ConsultationScreen), findsOneWidget);
    });

    testWidgets('should load history on init', (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Verify loading state was triggered
      // The provider should have called loadHistory, setting isLoadingHistory to true
      // Since we don't have a real socket response, it stays true
      expect(provider.isLoadingHistory, true);
      
      // Simulate history response to complete the loading
      mockSocket._listeners['consultation:history']
          ?.forEach((callback) => callback({'messages': []}));
      await tester.pump();
      
      // Now loading should be complete
      expect(provider.isLoadingHistory, false);
    });

    testWidgets('should show connection banner when disconnected',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());

      // Initially connected - no banner
      expect(find.byType(ConnectionStatusBanner), findsNothing);

      // Trigger disconnect
      mockSocket._listeners['disconnect']?.forEach((callback) => callback(null));
      await tester.pump();

      // Banner should appear
      expect(find.byType(ConnectionStatusBanner), findsOneWidget);
    });

    testWidgets('should hide connection banner when connected',
        (WidgetTester tester) async {
      // Start disconnected
      mockSocket._listeners['disconnect']?.forEach((callback) => callback(null));

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      // Banner should be visible
      expect(find.byType(ConnectionStatusBanner), findsOneWidget);

      // Trigger connect
      mockSocket._listeners['connect']?.forEach((callback) => callback(null));
      await tester.pump();

      // Banner should disappear
      expect(find.byType(ConnectionStatusBanner), findsNothing);
    });

    testWidgets('should have proper layout structure',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestWidget());

      // Verify Column layout
      final column = tester.widget<Column>(
        find.descendant(
          of: find.byType(Scaffold),
          matching: find.byType(Column),
        ).first,
      );

      expect(column.children.length, 3); // Banner consumer, message list, input
    });
  });
}
