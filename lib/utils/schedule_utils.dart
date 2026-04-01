import '../models/dashboard_model.dart';

class ScheduleUtils {
  // Cache for parsed time values to avoid repeated string parsing
  static final Map<String, int> _timeCache = {};
  
  /// Parse time string to minutes since midnight (cached)
  static int _parseTimeToMinutes(String timeString) {
    if (_timeCache.containsKey(timeString)) {
      return _timeCache[timeString]!;
    }
    
    try {
      final parts = timeString.split(':');
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      final totalMinutes = hours * 60 + minutes;
      
      _timeCache[timeString] = totalMinutes;
      return totalMinutes;
    } catch (e) {
      _timeCache[timeString] = 0;
      return 0;
    }
  }
  
  /// Sort schedules by time (optimized with caching)
  static List<ScheduleItem> sortSchedulesByTime(List<ScheduleItem> schedules) {
    final sorted = List<ScheduleItem>.from(schedules);
    
    // Use cached time parsing for efficient sorting
    sorted.sort((a, b) {
      final timeA = _parseTimeToMinutes(a.timeOfDay);
      final timeB = _parseTimeToMinutes(b.timeOfDay);
      return timeA.compareTo(timeB);
    });
    
    return sorted;
  }
  
  /// Calculate compliance statistics efficiently
  static Map<String, int> calculateCompliance(List<ScheduleItem> schedules) {
    int completed = 0;
    int missed = 0;
    int skipped = 0;
    int pending = 0;
    int late = 0;
    
    for (final schedule in schedules) {
      switch (schedule.todayStatus.toLowerCase()) {
        case 'completed':
          completed++;
          break;
        case 'missed':
          missed++;
          break;
        case 'late':
          late++;
          break;
        case 'skipped':
          skipped++;
          break;
        default:
          pending++;
      }
    }
    
    return {
      'completed': completed,
      'missed': missed,
      'late': late,
      'skipped': skipped,
      'pending': pending,
      'total': completed + missed + late + skipped + pending,
    };
  }
  
  /// Clear time cache (call when memory optimization needed)
  static void clearTimeCache() {
    _timeCache.clear();
  }
}

/// Index helper for efficient schedule lookups
class ScheduleIndex {
  final int patientIndex;
  final int scheduleIndex;
  
  const ScheduleIndex(this.patientIndex, this.scheduleIndex);
}

/// Efficient schedule lookup helper
class ScheduleLookup {
  final Map<String, ScheduleIndex> _scheduleIndexMap = {};
  
  /// Build index for fast schedule lookups
  void buildIndex(List<PatientData> patients) {
    _scheduleIndexMap.clear();
    
    for (int patientIndex = 0; patientIndex < patients.length; patientIndex++) {
      final patient = patients[patientIndex];
      for (int scheduleIndex = 0; scheduleIndex < patient.schedules.length; scheduleIndex++) {
        final schedule = patient.schedules[scheduleIndex];
        _scheduleIndexMap[schedule.id] = ScheduleIndex(patientIndex, scheduleIndex);
      }
    }
  }
  
  /// Find schedule index efficiently (O(1) lookup)
  ScheduleIndex? findScheduleIndex(String scheduleId) {
    return _scheduleIndexMap[scheduleId];
  }
  
  /// Clear index
  void clear() {
    _scheduleIndexMap.clear();
  }
}