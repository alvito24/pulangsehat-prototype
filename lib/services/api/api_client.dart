import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/config/env_config.dart';
import '../storage/secure_storage.dart';
import 'api_exceptions.dart';

class ApiClient {
  final String baseUrl;
  final SecureStorage _storage = SecureStorage();
  bool _isRefreshing = false;

  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? EnvConfig.baseUrl;

  /// Attempt to refresh the access token using the stored refresh token.
  /// Returns true if successful.
  Future<bool> _tryRefreshToken() async {
    if (_isRefreshing) return false; // Prevent concurrent refresh attempts
    _isRefreshing = true;

    try {
      final refreshToken = await _storage.getRefreshToken();
      final userId = await _storage.getUserId();       // ← wajib disertakan!
      if (refreshToken == null || userId == null) return false;

      final url = Uri.parse('$baseUrl/auth/refresh');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'refreshToken': refreshToken,
          'userId': userId,                            // ← backend wajib ini
        }),
      ).timeout(const Duration(seconds: 10));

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
    try {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(includeAuth: requiresAuth);

      final response = await http.post(
        url,
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 60));

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryHeaders = await _getHeaders(includeAuth: true);
          final retryResponse = await http.post(
            url,
            headers: retryHeaders,
            body: body != null ? json.encode(body) : null,
          ).timeout(const Duration(seconds: 60));
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on TimeoutException {
      throw ApiException('Request timed out', 408);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Request failed: $e');
    }
  }

  /// GET request
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? queryParams, // Alias for backward compatibility
    bool requiresAuth = true,
  }) async {
    try {
      final params = queryParameters ?? queryParams;
      final uri = Uri.parse('$baseUrl$path').replace(
        queryParameters: params,
      );
      final headers = await _getHeaders(includeAuth: requiresAuth);

      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 60));

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryHeaders = await _getHeaders(includeAuth: true);
          final retryResponse = await http.get(uri, headers: retryHeaders).timeout(const Duration(seconds: 60));
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Request failed: $e');
    }
  }

  /// Multipart POST request (for file uploads)
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required File file,
    required String fieldName,
    Map<String, String>? fields,
    bool requiresAuth = true,
  }) async {
    try {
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

      // Send request with extended timeout for OCR
      final streamedResponse = await request.send().timeout(const Duration(seconds: 120));
      final response = await http.Response.fromStream(streamedResponse);

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          // Retry the multipart request with new token
          final retryRequest = http.MultipartRequest('POST', url);
          final newToken = await _storage.getToken();
          if (newToken != null) {
            retryRequest.headers['Authorization'] = 'Bearer $newToken';
          }
          if (fields != null) {
            retryRequest.fields.addAll(fields);
          }
          
          // Re-add file
          final retryStream = http.ByteStream(file.openRead());
          final retryMultipartFile = http.MultipartFile(
            fieldName,
            retryStream,
            length,
            filename: filename,
            contentType: MediaType('image', ext == 'jpg' ? 'jpeg' : ext),
          );
          retryRequest.files.add(retryMultipartFile);
          
          final retryStreamedResponse = await retryRequest.send().timeout(const Duration(seconds: 120));
          final retryResponse = await http.Response.fromStream(retryStreamedResponse);
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on TimeoutException {
      throw ApiException('Upload timed out. Please try again.', 408);
    } catch (e) {
      throw ApiException('Upload failed: $e');
    }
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
    try {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(includeAuth: requiresAuth);

      final response = await http.put(
        url,
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 60));

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryHeaders = await _getHeaders(includeAuth: true);
          final retryResponse = await http.put(
            url,
            headers: retryHeaders,
            body: body != null ? json.encode(body) : null,
          ).timeout(const Duration(seconds: 60));
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on TimeoutException {
      throw ApiException('Request timed out', 408);
    } catch (e) {
      throw ApiException('Request failed: $e');
    }
  }

  /// PATCH request
  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(includeAuth: requiresAuth);

      final response = await http.patch(
        url,
        headers: headers,
        body: body != null ? json.encode(body) : null,
      ).timeout(const Duration(seconds: 60));

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryHeaders = await _getHeaders(includeAuth: true);
          final retryResponse = await http.patch(
            url,
            headers: retryHeaders,
            body: body != null ? json.encode(body) : null,
          ).timeout(const Duration(seconds: 60));
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on TimeoutException {
      throw ApiException('Request timed out', 408);
    } catch (e) {
      throw ApiException('Request failed: $e');
    }
  }

  /// DELETE request
  Future<Map<String, dynamic>> delete(
    String path, {
    bool requiresAuth = true,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$path');
      final headers = await _getHeaders(includeAuth: requiresAuth);

      final response = await http.delete(
        url,
        headers: headers,
      ).timeout(const Duration(seconds: 60));

      // Auto-refresh on 401 for authenticated requests
      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryHeaders = await _getHeaders(includeAuth: true);
          final retryResponse = await http.delete(
            url,
            headers: retryHeaders,
          ).timeout(const Duration(seconds: 60));
          return _handleResponse(retryResponse);
        }
      }

      return _handleResponse(response);
    } on SocketException {
      throw NetworkException('No internet connection');
    } on TimeoutException {
      throw ApiException('Request timed out', 408);
    } catch (e) {
      throw ApiException('Request failed: $e');
    }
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
