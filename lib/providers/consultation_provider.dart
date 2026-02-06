import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import '../models/consultation_types.dart';

/// Provider for managing consultation state and WebSocket communication
/// 
/// This provider handles:
/// - Message list management
/// - WebSocket event listeners
/// - Connection status tracking
/// - Loading states
class ConsultationProvider extends ChangeNotifier {
  // Socket will be injected from AppState or a socket service
  dynamic _socket;
  
  // Using package-private for testing
  @visibleForTesting
  List<ChatMessage> _messages = [];
  bool _isLoadingHistory = false;
  bool _isConnected = true;
  String? _errorMessage;
  bool _historyLoadFailed = false;
  
  // Getters
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isConnected => _isConnected;
  String? get errorMessage => _errorMessage;
  bool get historyLoadFailed => _historyLoadFailed;
  
  /// Initialize with socket instance
  void initialize(dynamic socket) {
    _socket = socket;
    _setupWebSocketListeners();
  }
  
  /// Setup WebSocket event listeners
  void _setupWebSocketListeners() {
    if (_socket == null) return;
    
    _socket.on('consultation:processing', _handleProcessing);
    _socket.on('consultation:response', _handleResponse);
    _socket.on('consultation:error', _handleError);
    _socket.on('consultation:history', _handleHistory);
    _socket.on('connect', _handleConnect);
    _socket.on('disconnect', _handleDisconnect);
  }
  
  /// Send a consultation message
  void sendMessage(String text) {
    if (_socket == null) {
      _errorMessage = 'Koneksi tidak tersedia';
      notifyListeners();
      return;
    }
    
    // Add user message to UI immediately (optimistic update)
    final userMessage = ChatMessage(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );
    
    _messages.add(userMessage);
    notifyListeners();
    
    // Send via WebSocket
    try {
      _socket.emit('consultation:send', {'message': text});
    } catch (e) {
      debugPrint('Error sending message: $e');
      _errorMessage = 'Gagal mengirim pesan';
      notifyListeners();
    }
  }
  
  /// Load consultation history
  void loadHistory({int limit = 50}) {
    if (_socket == null) {
      debugPrint('[ConsultationProvider] Cannot load history - socket is null');
      _historyLoadFailed = true;
      _errorMessage = 'Koneksi tidak tersedia';
      notifyListeners();
      return;
    }
    
    _isLoadingHistory = true;
    _historyLoadFailed = false;
    _errorMessage = null;
    notifyListeners();
    
    try {
      debugPrint('[ConsultationProvider] Emitting consultation:history event');
      _socket.emit('consultation:history', {'limit': limit});
      
      // Set timeout for history loading (10 seconds)
      Future.delayed(const Duration(seconds: 10), () {
        if (_isLoadingHistory) {
          debugPrint('[ConsultationProvider] History loading timeout');
          _isLoadingHistory = false;
          _historyLoadFailed = true;
          _errorMessage = 'Gagal memuat riwayat - timeout';
          notifyListeners();
        }
      });
    } catch (e) {
      debugPrint('Error loading history: $e');
      _isLoadingHistory = false;
      _historyLoadFailed = true;
      _errorMessage = 'Gagal memuat riwayat';
      notifyListeners();
    }
  }
  
  /// Handle processing indicator event
  void _handleProcessing(dynamic data) {
    try {
      final response = ConsultationProcessingResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
      
      debugPrint('[ConsultationProvider] Received processing indicator');
      debugPrint('[ConsultationProvider] Processing ID: ${response.messageId}');
      debugPrint('[ConsultationProvider] Processing text: ${response.text}');
      
      final processingMessage = ChatMessage.processingIndicator(response.text);
      
      // Override the ID with the one from backend
      final processingMessageWithId = ChatMessage(
        id: response.messageId,
        text: response.text,
        isUser: false,
        timestamp: response.timestamp,
        isProcessing: true,
      );
      
      _messages.add(processingMessageWithId);
      debugPrint('[ConsultationProvider] Added processing message with ID: ${processingMessageWithId.id}');
      debugPrint('[ConsultationProvider] Total messages: ${_messages.length}');
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error handling processing event: $e');
    }
  }
  
  /// Handle AI response event
  void _handleResponse(dynamic data) {
    try {
      final response = ConsultationMessageResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
      
      debugPrint('[ConsultationProvider] Received response: ${response.id}');
      debugPrint('[ConsultationProvider] Processing message ID: ${response.processingMessageId}');
      debugPrint('[ConsultationProvider] Messages before removal: ${_messages.length}');
      debugPrint('[ConsultationProvider] Processing messages: ${_messages.where((m) => m.isProcessing).length}');
      
      // Remove processing indicator if present
      if (response.processingMessageId != null) {
        debugPrint('[ConsultationProvider] Removing by ID: ${response.processingMessageId}');
        _messages.removeWhere((m) => m.id == response.processingMessageId);
      } else {
        // Remove any processing indicator
        debugPrint('[ConsultationProvider] Removing all processing indicators');
        _messages.removeWhere((m) => m.isProcessing);
      }
      
      debugPrint('[ConsultationProvider] Messages after removal: ${_messages.length}');
      debugPrint('[ConsultationProvider] Processing messages after removal: ${_messages.where((m) => m.isProcessing).length}');
      
      // Add AI response
      final aiMessage = ChatMessage.fromConsultationResponse(response);
      _messages.add(aiMessage);
      
      debugPrint('[ConsultationProvider] Added AI message, total messages: ${_messages.length}');
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error handling response event: $e');
    }
  }
  
  /// Handle error event
  void _handleError(dynamic data) {
    try {
      debugPrint('[ConsultationProvider] Received error event: $data');
      
      final error = ConsultationErrorResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
      
      // Remove processing indicator
      if (error.processingMessageId != null) {
        debugPrint('[ConsultationProvider] Removing processing indicator: ${error.processingMessageId}');
        _messages.removeWhere((m) => m.id == error.processingMessageId);
      } else {
        debugPrint('[ConsultationProvider] Removing all processing indicators');
        _messages.removeWhere((m) => m.isProcessing);
      }
      
      // Add error message as a system message in chat
      final errorMessage = ChatMessage(
        id: 'error_${DateTime.now().millisecondsSinceEpoch}',
        text: '❌ ${error.message}',
        isUser: false,
        timestamp: error.timestamp,
        hasSafetyConcern: true,
      );
      _messages.add(errorMessage);
      
      // Also set error message for banner/snackbar
      _errorMessage = error.message;
      notifyListeners();
      
      // Clear error after 10 seconds
      Future.delayed(const Duration(seconds: 10), () {
        if (_errorMessage == error.message) {
          _errorMessage = null;
          notifyListeners();
        }
      });
    } catch (e) {
      debugPrint('Error handling error event: $e');
    }
  }
  
  /// Handle history response event
  void _handleHistory(dynamic data) {
    try {
      debugPrint('[ConsultationProvider] Received history response');
      
      final history = ConsultationHistoryResponse.fromJson(
        Map<String, dynamic>.from(data),
      );
      
      _messages = history.messages
          .map((m) => ChatMessage.fromHistoryMessage(m))
          .toList();
      
      debugPrint('[ConsultationProvider] Loaded ${_messages.length} messages from history');
      
      _isLoadingHistory = false;
      _historyLoadFailed = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error handling history event: $e');
      _isLoadingHistory = false;
      _historyLoadFailed = true;
      _errorMessage = 'Gagal memuat riwayat';
      notifyListeners();
    }
  }
  
  /// Handle connection event
  void _handleConnect(dynamic _) {
    _isConnected = true;
    notifyListeners();
  }
  
  /// Handle disconnection event
  void _handleDisconnect(dynamic _) {
    _isConnected = false;
    notifyListeners();
  }
  
  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
  
  /// Cleanup
  @override
  void dispose() {
    if (_socket != null) {
      _socket.off('consultation:processing');
      _socket.off('consultation:response');
      _socket.off('consultation:error');
      _socket.off('consultation:history');
      _socket.off('connect');
      _socket.off('disconnect');
    }
    super.dispose();
  }
  
  /// Test helper to add messages directly (for testing only)
  @visibleForTesting
  void addMessageForTesting(ChatMessage message) {
    _messages.add(message);
  }
}
