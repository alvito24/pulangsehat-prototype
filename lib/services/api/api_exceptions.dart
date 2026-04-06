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
  NetworkException([super.message = 'Network error occurred']);
}

class ServerException extends ApiException {
  ServerException([String message = 'Server error occurred'])
    : super(message, 500);
}
