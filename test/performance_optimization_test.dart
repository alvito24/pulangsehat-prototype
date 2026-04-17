import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:pulangsehatprototype/services/performance_monitor.dart';
import 'package:pulangsehatprototype/services/api/api_client.dart';

/// Test to verify performance optimizations are working correctly
void main() {
  // Initialize Flutter binding for tests
  TestWidgetsFlutterBinding.ensureInitialized();
  
  group('Performance Optimization Tests', () {
    test('PerformanceMonitor should initialize correctly', () {
      final monitor = PerformanceMonitor();
      
      // Test initial state
      expect(monitor.currentFPS, equals(0.0));
      expect(monitor.droppedFrames, equals(0));
      expect(monitor.performanceStatus, equals('good'));
      expect(monitor.isPerformanceDegraded, isFalse);
      expect(monitor.isPerformanceSeverelyDegraded, isFalse);
      
      // Test metrics
      final metrics = monitor.getPerformanceMetrics();
      expect(metrics['isMonitoring'], isFalse);
      expect(metrics['currentFPS'], equals(0.0));
      expect(metrics['droppedFrames'], equals(0));
      expect(metrics['performanceStatus'], equals('good'));
    });
    
    test('PerformanceMonitor should handle monitoring lifecycle', () {
      final monitor = PerformanceMonitor();
      
      // Start monitoring
      monitor.startMonitoring();
      expect(monitor.getPerformanceMetrics()['isMonitoring'], isTrue);
      
      // Stop monitoring
      monitor.stopMonitoring();
      expect(monitor.getPerformanceMetrics()['isMonitoring'], isFalse);
      
      // Reset
      monitor.reset();
      expect(monitor.droppedFrames, equals(0));
      
      // Dispose
      monitor.dispose();
    });
    
    test('ApiClient should initialize with performance monitoring', () {
      final client = ApiClient(baseUrl: 'http://localhost:8001');
      
      // Test connection status
      final status = client.getConnectionStatus();
      expect(status['isConnected'], isTrue);
      expect(status['consecutiveFailures'], equals(0));
      expect(status['isDegraded'], isFalse);
      expect(status['activeRequests'], equals(0));
      expect(status['performanceStatus'], equals('good'));
      
      // Test connection health
      expect(client.isConnected, isTrue);
      expect(client.consecutiveFailures, equals(0));
      expect(client.isDegraded, isFalse);
      
      // Clean up
      client.dispose();
    });
    
    test('ApiClient should handle connection state management', () {
      final client = ApiClient(baseUrl: 'http://localhost:8001');
      
      // Test reset functionality
      client.resetConnectionState();
      expect(client.isConnected, isTrue);
      expect(client.consecutiveFailures, equals(0));
      
      // Test status information
      final status = client.getConnectionStatus();
      expect(status.containsKey('isConnected'), isTrue);
      expect(status.containsKey('consecutiveFailures'), isTrue);
      expect(status.containsKey('isDegraded'), isTrue);
      expect(status.containsKey('activeRequests'), isTrue);
      expect(status.containsKey('averageRequestTime'), isTrue);
      expect(status.containsKey('performanceStatus'), isTrue);
      
      client.dispose();
    });
  });
}