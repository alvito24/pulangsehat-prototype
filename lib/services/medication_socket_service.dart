import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../core/config/env_config.dart';
import 'storage/secure_storage.dart';

/// Real-time WebSocket service for medication updates
/// Handles connection, authentication, and event listeners
class MedicationSocketService {
  io.Socket? _socket;
  final SecureStorage _storage = SecureStorage();
  final _statusUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _missedAlertController =
      StreamController<Map<String, dynamic>>.broadcast();

  bool _isConnected = false;

  /// Stream for medication status updates (for caregivers)
  Stream<Map<String, dynamic>> get statusUpdates =>
      _statusUpdateController.stream;

  /// Stream for missed medication alerts (for caregivers)
  Stream<Map<String, dynamic>> get missedAlerts =>
      _missedAlertController.stream;

  bool get isConnected => _isConnected;

  /// Connect to WebSocket server with authentication
  Future<void> connect() async {
    if (_isConnected && _socket != null) {
      return;
    }

    try {
      final token = await _storage.getToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      _socket = io.io(
        EnvConfig.socketUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableAutoConnect()
            .enableReconnection()
            .setAuth({'token': token})
            .build(),
      );

      _setupListeners();
    } catch (e) {
      debugPrint('Socket connection error: $e');
      rethrow;
    }
  }

  /// Setup event listeners
  void _setupListeners() {
    if (_socket == null) {
      return;
    }

    _socket!.onConnect((_) {
      _isConnected = true;
      debugPrint('Connected to WebSocket');
    });

    _socket!.onDisconnect((_) {
      _isConnected = false;
      debugPrint('Disconnected from WebSocket');
    });

    _socket!.onConnectError((error) {
      _isConnected = false;
      debugPrint('Connection error: $error');
    });

    _socket!.onError((error) {
      debugPrint('Socket error: $error');
    });

    _socket!.on('medication:status-update', (data) {
      if (data is Map<String, dynamic>) {
        _statusUpdateController.add(data);
      }
    });

    _socket!.on('medication:missed-alert', (data) {
      if (data is Map<String, dynamic>) {
        _missedAlertController.add(data);
      }
    });
  }

  /// Emit medication completed event (for patients)
  void markMedicationCompleted(String scheduleId, {String? notes}) {
    if (_socket == null || !_isConnected) {
      debugPrint('Socket not connected, cannot emit event');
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
      debugPrint('Socket not connected, cannot emit event');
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
  }
}
