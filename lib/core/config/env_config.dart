import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  /// Get API base URL from .env file
  /// Falls back to localhost if not set
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://localhost:8001';
}

