import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  /// Get API base URL from .env file
  /// Falls back to localhost if not set
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://localhost:8001';
  
  /// Get WebSocket URL from .env file
  /// Falls back to localhost WebSocket if not set
  static String get socketUrl => dotenv.env['SOCKET_URL'] ?? 'ws://localhost:8001';
}

