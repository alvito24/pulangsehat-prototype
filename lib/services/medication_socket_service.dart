import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../core/config/env_config.dart';
import 'storage/secure_storage.dart';

/// Real-time WebSocket service for medication updates
/// Handles connection, authentication, and event listeners
class MedicationSocketService {
  IO.Socket? _socket;
  final SecureStorage _storage = SecureStorage();
  final _statusUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _missedAlertController = StreamController<Map<String, dynamic>>.broadcast();
  
  // Family Sync controllers
  final _familySyncUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  final _familyMemberConnectedController = StreamController<Map<String, dynamic>>.broadcast();
  final _familyMemberDisconnectedController = StreamController<Map<String, dynamic>>.broadcast();
  final _vitalsUpdateController = StreamController<Map<String, dynamic>>.broadcast();
  
  bool _isConnected = false;
  
  /// Stream for medication status updates (for caregivers)
  Stream<Map<String, dynamic>> get statusUpdates => _statusUpdateController.stream;
  
  /// Stream for missed medication alerts (for caregivers)
  Stream<Map<String, dynamic>> get missedAlerts => _missedAlertController.stream;
  
  // Family Sync Streams
  Stream<Map<String, dynamic>> get familySyncUpdates => _familySyncUpdateController.stream;
  Stream<Map<String, dynamic>> get familyMemberConnected => _familyMemberConnectedController.stream;
  Stream<Map<String, dynamic>> get familyMemberDisconnected => _familyMemberDisconnectedController.stream;
  Stream<Map<String, dynamic>> get vitalsUpdates => _vitalsUpdateController.stream;

  bool get isConnected => _isConnected;

  /// Connect to WebSocket server with authentication
  Future<void> connect() async {
    if (_isConnected && _socket != null) {
      return; // Already connected
    }

    try {
      final token = await _storage.getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      _socket = IO.io(
        EnvConfig.socketUrl,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .enableReconnection()
            .setAuth({'token': token})
            .build(),
      );

      _setupListeners();
      
    } catch (e) {
      print('Socket connection error: $e');
      rethrow;
    }
  }

  /// Setup event listeners
  void _setupListeners() {
    if (_socket == null) return;

    _socket!.onConnect((_) {
      _isConnected = true;
      print('✅ Connected to WebSocket');
      // Automatically subscribe to family sync when connected/reconnected
      subscribeToFamilySync();
    });

    _socket!.onDisconnect((_) {
      _isConnected = false;
      print('❌ Disconnected from WebSocket');
    });

    _socket!.onConnectError((error) {
      _isConnected = false;
      print('Connection error: $error');
    });

    _socket!.onError((error) {
      print('Socket error: $error');
    });

    // Listen for medication status updates (for caregivers)
    _socket!.on('medication:status-update', (data) {
      if (data is Map<String, dynamic>) {
        _statusUpdateController.add(data);
      }
    });

    // Listen for missed medication alerts (for caregivers)
    _socket!.on('medication:missed-alert', (data) {
      if (data is Map<String, dynamic>) {
        _missedAlertController.add(data);
      }
    });

    // Listen for Family Sync events
    _socket!.on('family:sync-update', (data) {
      if (data is Map<String, dynamic>) {
        _familySyncUpdateController.add(data);
      }
    });

    _socket!.on('family:member-connected', (data) {
      if (data is Map<String, dynamic>) {
        _familyMemberConnectedController.add(data);
      }
    });

    _socket!.on('family:member-disconnected', (data) {
      if (data is Map<String, dynamic>) {
        _familyMemberDisconnectedController.add(data);
      }
    });

    _socket!.on('vitals:update', (data) {
      if (data is Map<String, dynamic>) {
        _vitalsUpdateController.add(data);
      }
    });
  }

  /// Subscribe to family sync
  void subscribeToFamilySync() {
    if (_socket == null || !_isConnected) return;
    _socket!.emit('family:subscribe');
  }

  /// Emit medication completed event (for patients)
  void markMedicationCompleted(String scheduleId, {String? notes}) {
    if (_socket == null || !_isConnected) {
      print('⚠️ Socket not connected, cannot emit event');
      return;
    }

    _socket!.emit('medication:completed', {
      'scheduleId': scheduleId,
      'status': 'completed',
      'timestamp': DateTime.now().toIso8601String(),
      if (notes != null) 'notes': notes,
    });
  }

  /// Emit medication skipped event (for patients)
  void markMedicationSkipped(String scheduleId, {String? notes}) {
    if (_socket == null || !_isConnected) {
      print('⚠️ Socket not connected, cannot emit event');
      return;
    }

    _socket!.emit('medication:skipped', {
      'scheduleId': scheduleId,
      'status': 'skipped',
      'timestamp': DateTime.now().toIso8601String(),
      if (notes != null) 'notes': notes,
    });
  }

  /// Disconnect from WebSocket
  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
      _isConnected = false;
    }
  }

  /// Dispose resources
  void dispose() {
    disconnect();
    _statusUpdateController.close();
    _missedAlertController.close();
    _familySyncUpdateController.close();
    _familyMemberConnectedController.close();
    _familyMemberDisconnectedController.close();
    _vitalsUpdateController.close();
  }
}
