import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/config/env_config.dart';
import '../storage/secure_storage.dart';
import 'api_exceptions.dart';

class ApiClient {
  final String baseUrl;
  final SecureStorage _storage = SecureStorage();
  bool _isRefreshing = false;
  
  // HTTP client with connection pooling and keep-alive
  late final http.Client _httpClient;
  
  // Connection state monitoring
  bool _isConnected = true;
  DateTime? _lastConnectionCheck;
  int _consecutiveFailures = 0;
  
  // Performance monitoring
  final List<Duration> _requestDurations = [];
  int _activeRequests = 0;
  DateTime? _lastPerformanceCheck;
  
  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _baseDelay = Duration(milliseconds: 500);
  static const Duration _maxDelay = Duration(seconds: 30);
  static const double _backoffMultiplier = 2.0;
  static const double _jitterFactor = 0.1;
  
  // Timeout configuration
  static const Duration _shortTimeout = Duration(seconds: 10);
  static const Duration _mediumTimeout = Duration(seconds: 30);
  static const Duration _longTimeout = Duration(seconds: 60);
  static const Duration _uploadTimeout = Duration(seconds: 120);
  
  // Performance thresholds
  static const int _maxConcurrentRequests = 5;
  static const Duration _performanceWarningThreshold = Duration(seconds: 2);

  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? _getBaseUrl() {
    _initializeHttpClient();
  }

  /// Get base URL with fallback for testing
  static String _getBaseUrl() {
    try {
      return EnvConfig.baseUrl;
    } catch (e) {
      // Fallback for tests when dotenv is not initialized
      return 'http://localhost:8001';
    }
  }

  /// Initialize HTTP client with connection pooling and keep-alive settings
  void _initializeHttpClient() {
    _httpClient = http.Client();
    
    // Note: IOClient configuration is not available in all environments
    // The default http.Client already provides reasonable connection pooling
    debugPrint('ApiClient: HTTP client initialized with default connection pooling');
  }

  /// Monitor performance and prevent main thread blocking
  Future<T> _withPerformanceMonitoring<T>(
    Future<T> Function() operation, {
    required String operationType,
  }) async {
    // Check if we're approaching the concurrent request limit
    if (_activeRequests >= _maxConcurrentRequests) {
      debugPrint('ApiClient: High concurrent request load ($_activeRequests active)');
      
      // Wait briefly to prevent overwhelming the system
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    _activeRequests++;
    final stopwatch = Stopwatch()..start();
    
    try {
      final result = await operation();
      
      stopwatch.stop();
      final duration = stopwatch.elapsed;
      
      // Track request performance
      _requestDurations.add(duration);
      if (_requestDurations.length > 50) {
        _requestDurations.removeAt(0); // Keep only recent measurements
      }
      
      // Log performance warnings
      if (duration > _performanceWarningThreshold) {
        debugPrint('ApiClient: Slow $operationType request: ${duration.inMilliseconds}ms');
      }
      
      // Periodic performance analysis
      _analyzePerformance();
      
      return result;
    } finally {
      _activeRequests--;
    }
  }

  /// Analyze performance metrics and provide warnings
  void _analyzePerformance() {
    final now = DateTime.now();
    
    // Only analyze every 30 seconds to avoid overhead
    if (_lastPerformanceCheck != null && 
        now.difference(_lastPerformanceCheck!).inSeconds < 30) {
      return;
    }
    
    _lastPerformanceCheck = now;
    
    if (_requestDurations.isNotEmpty) {
      final avgDuration = _requestDurations.fold<int>(
        0, (sum, duration) => sum + duration.inMilliseconds
      ) / _requestDurations.length;
      
      final slowRequests = _requestDurations
          .where((d) => d > _performanceWarningThreshold)
          .length;
      
      if (avgDuration > 1000) { // Average > 1 second
        debugPrint('ApiClient: Performance warning - Average request time: ${avgDuration.toStringAsFixed(0)}ms');
      }
      
      if (slowRequests > _requestDurations.length * 0.3) { // >30% slow requests
        debugPrint('ApiClient: Performance warning - $slowRequests/${_requestDurations.length} requests are slow');
      }
    }
  }

  /// Check connection health
  Future<bool> _checkConnectionHealth() async {
    try {
      final now = DateTime.now();
      // Only check connection health every 30 seconds to avoid excessive requests
      if (_lastConnectionCheck != null && 
          now.difference(_lastConnectionCheck!).inSeconds < 30) {
        return _isConnected;
      }
      
      final response = await _httpClient.head(
        Uri.parse('$baseUrl/health'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 5));
      
      _lastConnectionCheck = now;
      _isConnected = response.statusCode < 400;
      
      if (_isConnected) {
        _consecutiveFailures = 0;
      }
      
      return _isConnected;
    } catch (e) {
      _lastConnectionCheck = DateTime.now();
      _isConnected = false;
      _consecutiveFailures++;
      return false;
    }
  }

  /// Calculate exponential backoff delay with jitter
  Duration _calculateBackoffDelay(int attempt) {
    final baseDelayMs = _baseDelay.inMilliseconds;
    final exponentialDelay = baseDelayMs * pow(_backoffMultiplier, attempt);
    
    // Add jitter to prevent thundering herd
    final jitter = Random().nextDouble() * _jitterFactor * exponentialDelay;
    final totalDelayMs = (exponentialDelay + jitter).round();
    
    // Cap at maximum delay
    final cappedDelayMs = totalDelayMs.clamp(baseDelayMs, _maxDelay.inMilliseconds);
    
    return Duration(milliseconds: cappedDelayMs);
  }

  /// Get appropriate timeout based on operation type
  Duration _getTimeoutForOperation(String operation, int attempt) {
    Duration baseTimeout;
    
    switch (operation) {
      case 'auth':
      case 'health':
        baseTimeout = _shortTimeout;
        break;
      case 'upload':
        baseTimeout = _uploadTimeout;
        break;
      case 'heavy':
        baseTimeout = _longTimeout;
        break;
      default:
        baseTimeout = _mediumTimeout;
    }
    
    // Progressive timeout increases for retries
    final multiplier = 1.0 + (attempt * 0.5);
    final progressiveTimeout = Duration(
      milliseconds: (baseTimeout.inMilliseconds * multiplier).round()
    );
    
    return progressiveTimeout;
  }

  /// Execute request with retry logic and exponential backoff
  Future<T> _executeWithRetry<T>(
    Future<T> Function() operation, {
    String operationType = 'default',
    bool requiresAuth = false,
  }) async {
    return _withPerformanceMonitoring<T>(
      () async {
        Exception? lastException;
        
        for (int attempt = 0; attempt <= _maxRetries; attempt++) {
          try {
            // Check connection health before attempting request
            if (attempt > 0) {
              final isHealthy = await _checkConnectionHealth();
              if (!isHealthy && _consecutiveFailures > 2) {
                throw ConnectionHealthException('Connection health check failed after multiple attempts');
              }
            }
            
            final result = await operation();
            
            // Reset failure count on success
            _consecutiveFailures = 0;
            _isConnected = true;
            
            return result;
          } on SocketException catch (e) {
            lastException = NetworkException('No internet connection: ${e.message}');
            _isConnected = false;
            _consecutiveFailures++;
          } on TimeoutException catch (e) {
            lastException = ApiException('Request timed out: ${e.message}', 408);
            _consecutiveFailures++;
          } on UnauthorizedException {
            // Don't retry auth failures unless we can refresh token
            if (requiresAuth && attempt == 0) {
              final refreshed = await _tryRefreshToken();
              if (refreshed) {
                continue; // Retry with new token
              }
            }
            rethrow;
          } on ServerException catch (e) {
            lastException = e;
            _consecutiveFailures++;
          } on ApiException catch (e) {
            // Don't retry client errors (4xx except 401, 408, 429)
            if (e.statusCode != null && 
                e.statusCode! >= 400 && 
                e.statusCode! < 500 && 
                e.statusCode != 401 && 
                e.statusCode != 408 && 
                e.statusCode != 429) {
              rethrow;
            }
            lastException = e;
            _consecutiveFailures++;
          } catch (e) {
            lastException = ApiException('Unexpected error: $e');
            _consecutiveFailures++;
          }
          
          // Don't wait after the last attempt
          if (attempt < _maxRetries) {
            final delay = _calculateBackoffDelay(attempt);
            await Future.delayed(delay);
          }
        }
        
        // All retries exhausted
        throw lastException ?? RetryExhaustedException('Request failed', _maxRetries + 1);
      },
      operationType: operationType,
    );
  }

  /// Attempt to refresh the access token using the stored refresh token.
  /// Returns true if successful.
  Future<bool> _tryRefreshToken() async {
    if (_isRefreshing) return false; // Prevent concurrent refresh attempts
    _isRefreshing = true;

    try {
      final refreshToken = await _storage.getRefreshToken();
      final userId = await _storage.getUserId();       // ← wajib disertakan!
      if (refreshToken == null || userId == null) return false;

      final result = await _executeWithRetry<bool>(
        () async {
          final url = Uri.parse('$baseUrl/auth/refresh');
          final timeout = _getTimeoutForOperation('auth', 0);
          
          final response = await _httpClient.post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'refreshToken': refreshToken,
              'userId': userId,                            // ← backend wajib ini
            }),
          ).timeout(timeout);

          if (response.statusCode == 200) {
            final body = json.decode(response.body) as Map<String, dynamic>;
            final data = body['data'] as Map<String, dynamic>?;
            if (data != null) {
              final newAccessToken = data['accessToken'] as String?;
              final newRefreshToken = data['refreshToken'] as String?;
              if (newAccessToken != null) {
                await _storage.saveToken(newAccessToken);
              }
              if (newRefreshToken != null) {
                await _storage.saveRefreshToken(newRefreshToken);
              }
              return true;
            }
          }
          return false;
        },
        operationType: 'auth',
        requiresAuth: false,
      );
      
      return result;
    } catch (e) {
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  /// Get headers with optional authentication
  Future<Map<String, String>> _getHeaders({bool includeAuth = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (includeAuth) {
      final token = await _storage.getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// POST request
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final url = Uri.parse('$baseUrl$path');
        final headers = await _getHeaders(includeAuth: requiresAuth);
        final timeout = _getTimeoutForOperation('default', 0);

        final response = await _httpClient.post(
          url,
          headers: headers,
          body: body != null ? json.encode(body) : null,
        ).timeout(timeout);

        return _handleResponse(response);
      },
      operationType: 'default',
      requiresAuth: requiresAuth,
    );
  }

  /// GET request
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? queryParams, // Alias for backward compatibility
    bool requiresAuth = true,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final params = queryParameters ?? queryParams;
        final uri = Uri.parse('$baseUrl$path').replace(
          queryParameters: params,
        );
        final headers = await _getHeaders(includeAuth: requiresAuth);
        final timeout = _getTimeoutForOperation('default', 0);

        final response = await _httpClient.get(uri, headers: headers).timeout(timeout);

        return _handleResponse(response);
      },
      operationType: 'default',
      requiresAuth: requiresAuth,
    );
  }

  /// Multipart POST request (for file uploads)
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required File file,
    required String fieldName,
    Map<String, String>? fields,
    bool requiresAuth = true,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final url = Uri.parse('$baseUrl$path');
        final request = http.MultipartRequest('POST', url);

        // Add headers (Auth)
        if (requiresAuth) {
          final token = await _storage.getToken();
          if (token != null) {
            request.headers['Authorization'] = 'Bearer $token';
          }
        }

        // Add fields
        if (fields != null) {
          request.fields.addAll(fields);
        }

        // Add file
        final stream = http.ByteStream(file.openRead());
        final length = await file.length();
        
        final filename = file.path.split('/').last;
        final ext = filename.split('.').last.toLowerCase();
        
        final multipartFile = http.MultipartFile(
          fieldName,
          stream,
          length,
          filename: filename,
          contentType: MediaType('image', ext == 'jpg' ? 'jpeg' : ext),
        );
        
        request.files.add(multipartFile);

        // Send request with extended timeout for uploads
        final timeout = _getTimeoutForOperation('upload', 0);
        final streamedResponse = await request.send().timeout(timeout);
        final response = await http.Response.fromStream(streamedResponse);

        return _handleResponse(response);
      },
      operationType: 'upload',
      requiresAuth: requiresAuth,
    );
  }

  /// Upload file (alias for postMultipart)
  Future<Map<String, dynamic>> uploadFile(
    String path,
    String filePath, {
    required String fieldName,
    Map<String, String>? fields,
    bool requiresAuth = true,
  }) async {
    final file = File(filePath);
    return postMultipart(
      path,
      file: file,
      fieldName: fieldName,
      fields: fields,
      requiresAuth: requiresAuth,
    );
  }

  /// PUT request
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final url = Uri.parse('$baseUrl$path');
        final headers = await _getHeaders(includeAuth: requiresAuth);
        final timeout = _getTimeoutForOperation('default', 0);

        final response = await _httpClient.put(
          url,
          headers: headers,
          body: body != null ? json.encode(body) : null,
        ).timeout(timeout);

        return _handleResponse(response);
      },
      operationType: 'default',
      requiresAuth: requiresAuth,
    );
  }

  /// PATCH request
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final url = Uri.parse('$baseUrl$path');
        final headers = await _getHeaders(includeAuth: requiresAuth);
        final timeout = _getTimeoutForOperation('default', 0);

        final response = await _httpClient.patch(
          url,
          headers: headers,
          body: body != null ? json.encode(body) : null,
        ).timeout(timeout);

        return _handleResponse(response);
      },
      operationType: 'default',
      requiresAuth: requiresAuth,
    );
  }

  /// DELETE request
  Future<Map<String, dynamic>> delete(
    String path, {
    bool requiresAuth = true,
  }) async {
    return _executeWithRetry<Map<String, dynamic>>(
      () async {
        final url = Uri.parse('$baseUrl$path');
        final headers = await _getHeaders(includeAuth: requiresAuth);
        final timeout = _getTimeoutForOperation('default', 0);

        final response = await _httpClient.delete(
          url,
          headers: headers,
        ).timeout(timeout);

        return _handleResponse(response);
      },
      operationType: 'default',
      requiresAuth: requiresAuth,
    );
  }

  /// Get current connection status
  bool get isConnected => _isConnected;

  /// Get consecutive failure count
  int get consecutiveFailures => _consecutiveFailures;

  /// Force connection health check
  Future<bool> checkConnectionHealth() => _checkConnectionHealth();

  /// Reset connection state (useful for manual recovery)
  void resetConnectionState() {
    _isConnected = true;
    _consecutiveFailures = 0;
    _lastConnectionCheck = null;
  }

  /// Check if the client is in degraded mode
  bool get isDegraded => _consecutiveFailures > 1;

  /// Get connection health status
  Map<String, dynamic> getConnectionStatus() {
    return {
      'isConnected': _isConnected,
      'consecutiveFailures': _consecutiveFailures,
      'isDegraded': isDegraded,
      'lastConnectionCheck': _lastConnectionCheck?.toIso8601String(),
      'activeRequests': _activeRequests,
      'averageRequestTime': _getAverageRequestTime(),
      'performanceStatus': _getPerformanceStatus(),
    };
  }

  /// Get average request time in milliseconds
  double _getAverageRequestTime() {
    if (_requestDurations.isEmpty) return 0.0;
    
    final totalMs = _requestDurations.fold<int>(
      0, (sum, duration) => sum + duration.inMilliseconds
    );
    
    return totalMs / _requestDurations.length;
  }

  /// Get performance status
  String _getPerformanceStatus() {
    final avgTime = _getAverageRequestTime();
    final slowRequests = _requestDurations
        .where((d) => d > _performanceWarningThreshold)
        .length;
    
    if (avgTime > 2000) return 'poor';
    if (avgTime > 1000 || slowRequests > _requestDurations.length * 0.3) return 'degraded';
    return 'good';
  }

  /// Dispose of resources and close HTTP client
  void dispose() {
    _httpClient.close();
  }

  /// Handle HTTP response
  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    
    if (statusCode >= 200 && statusCode < 300) {
      if (response.body.isEmpty) {
        return {};
      }
      return json.decode(response.body) as Map<String, dynamic>;
    }

    // Handle errors
    String errorMessage = 'Request failed';
    try {
      final errorBody = json.decode(response.body) as Map<String, dynamic>;
      errorMessage = (errorBody['message'] as List?)?.join(', ') ??
          errorBody['message']?.toString() ??
          errorMessage;
    } catch (_) {
      errorMessage = response.body.isNotEmpty ? response.body : errorMessage;
    }

    if (statusCode == 401) {
      throw UnauthorizedException(errorMessage);
    } else if (statusCode >= 500) {
      throw ServerException(errorMessage);
    } else {
      throw ApiException(errorMessage, statusCode);
    }
  }
}
