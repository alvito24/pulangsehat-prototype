import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Performance monitoring service to track frame rate and system performance
class PerformanceMonitor {
  static final PerformanceMonitor _instance = PerformanceMonitor._internal();
  factory PerformanceMonitor() => _instance;
  PerformanceMonitor._internal();

  // Frame rate monitoring
  final List<Duration> _frameDurations = [];
  int _droppedFrames = 0;
  DateTime? _lastFrameTime;
  bool _isMonitoring = false;
  
  // Performance thresholds
  static const Duration _frameDropThreshold = Duration(microseconds: 33333); // 30 FPS
  static const int _maxFrameHistory = 120; // 2 seconds at 60 FPS
  
  // Callbacks for performance events
  final List<VoidCallback> _performanceWarningCallbacks = [];
  
  /// Start monitoring frame rate
  void startMonitoring() {
    if (_isMonitoring) return;
    
    _isMonitoring = true;
    _droppedFrames = 0;
    _frameDurations.clear();
    
    debugPrint('PerformanceMonitor: Started monitoring frame rate');
    
    // Add frame callback to monitor rendering performance
    SchedulerBinding.instance.addPersistentFrameCallback(_onFrame);
  }
  
  /// Stop monitoring frame rate
  void stopMonitoring() {
    if (!_isMonitoring) return;
    
    _isMonitoring = false;
    // Note: removePersistentFrameCallback is not available in all Flutter versions
    // The callback will be ignored when _isMonitoring is false
    
    debugPrint('PerformanceMonitor: Stopped monitoring frame rate');
  }
  
  /// Frame callback to track performance
  void _onFrame(Duration timestamp) {
    if (!_isMonitoring) return;
    
    final now = DateTime.now();
    
    if (_lastFrameTime != null) {
      final frameDuration = now.difference(_lastFrameTime!);
      
      // Track frame duration
      _frameDurations.add(frameDuration);
      if (_frameDurations.length > _maxFrameHistory) {
        _frameDurations.removeAt(0);
      }
      
      // Check for dropped frames
      if (frameDuration > _frameDropThreshold) {
        _droppedFrames++;
        
        // Log significant frame drops
        if (frameDuration.inMilliseconds > 50) {
          debugPrint('PerformanceMonitor: Significant frame drop: ${frameDuration.inMilliseconds}ms');
        }
        
        // Trigger warning if too many frames dropped
        if (_droppedFrames > 40) {
          _triggerPerformanceWarning();
        }
      }
    }
    
    _lastFrameTime = now;
  }
  
  /// Trigger performance warning callbacks
  void _triggerPerformanceWarning() {
    debugPrint('PerformanceMonitor: Performance warning - $droppedFrames frames dropped');
    
    for (final callback in _performanceWarningCallbacks) {
      try {
        callback();
      } catch (e) {
        debugPrint('PerformanceMonitor: Error in warning callback: $e');
      }
    }
  }
  
  /// Add callback for performance warnings
  void addPerformanceWarningCallback(VoidCallback callback) {
    _performanceWarningCallbacks.add(callback);
  }
  
  /// Remove callback for performance warnings
  void removePerformanceWarningCallback(VoidCallback callback) {
    _performanceWarningCallbacks.remove(callback);
  }
  
  /// Get current frame rate (FPS)
  double get currentFPS {
    if (_frameDurations.isEmpty) return 0.0;
    
    final recentFrames = _frameDurations.length > 30 
        ? _frameDurations.sublist(_frameDurations.length - 30)
        : _frameDurations;
    
    if (recentFrames.isEmpty) return 0.0;
    
    final avgDuration = recentFrames.fold<int>(
      0, (sum, duration) => sum + duration.inMicroseconds
    ) / recentFrames.length;
    
    return 1000000 / avgDuration; // Convert to FPS
  }
  
  /// Get number of dropped frames
  int get droppedFrames => _droppedFrames;
  
  /// Check if performance is degraded
  bool get isPerformanceDegraded => _droppedFrames > 10;
  
  /// Check if performance is severely degraded
  bool get isPerformanceSeverelyDegraded => _droppedFrames > 40;
  
  /// Get average frame time in milliseconds
  double get averageFrameTime {
    if (_frameDurations.isEmpty) return 0.0;
    
    final avgMicroseconds = _frameDurations.fold<int>(
      0, (sum, duration) => sum + duration.inMicroseconds
    ) / _frameDurations.length;
    
    return avgMicroseconds / 1000; // Convert to milliseconds
  }
  
  /// Get performance status
  String get performanceStatus {
    if (_droppedFrames > 40) return 'poor';
    if (_droppedFrames > 10) return 'degraded';
    return 'good';
  }
  
  /// Get performance metrics
  Map<String, dynamic> getPerformanceMetrics() {
    return {
      'isMonitoring': _isMonitoring,
      'currentFPS': currentFPS,
      'droppedFrames': _droppedFrames,
      'averageFrameTime': averageFrameTime,
      'performanceStatus': performanceStatus,
      'isPerformanceDegraded': isPerformanceDegraded,
      'isPerformanceSeverelyDegraded': isPerformanceSeverelyDegraded,
      'frameHistoryCount': _frameDurations.length,
    };
  }
  
  /// Reset performance counters
  void reset() {
    _droppedFrames = 0;
    _frameDurations.clear();
    _lastFrameTime = null;
    
    debugPrint('PerformanceMonitor: Performance counters reset');
  }
  
  /// Dispose of resources
  void dispose() {
    stopMonitoring();
    _performanceWarningCallbacks.clear();
    _frameDurations.clear();
  }
}