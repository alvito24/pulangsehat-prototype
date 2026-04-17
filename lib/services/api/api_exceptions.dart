/// Custom exceptions for API errors
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class UnauthorizedException extends ApiException {
  UnauthorizedException([String message = 'Unauthorized'])
      : super(message, 401);
}

class NetworkException extends ApiException {
  NetworkException([String message = 'Network error occurred'])
      : super(message);
}

class ServerException extends ApiException {
  ServerException([String message = 'Server error occurred'])
      : super(message, 500);
}

/// Exception for connection health issues
class ConnectionHealthException extends NetworkException {
  ConnectionHealthException([String message = 'Connection health check failed'])
      : super(message);
}

/// Exception for retry exhaustion
class RetryExhaustedException extends ApiException {
  final int attemptCount;
  
  RetryExhaustedException(String message, this.attemptCount)
      : super('$message (after $attemptCount attempts)');
}

/// Exception for degraded service mode
class ServiceDegradedException extends ApiException {
  ServiceDegradedException([String message = 'Service is in degraded mode'])
      : super(message, 503);
}
