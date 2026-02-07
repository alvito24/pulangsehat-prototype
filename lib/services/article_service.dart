import '../models/health_article.dart';
import '../models/article_read.dart';
import '../models/saved_article.dart';
import '../models/shared_article.dart';
import '../models/reading_streak.dart';
import 'api/api_client.dart';

class ArticleService {
  final ApiClient _client = ApiClient();

  /// Get articles with filters and pagination
  Future<Map<String, dynamic>> getArticles({
    int page = 1,
    int limit = 10,
    String? category,
    String? tier,
    String? difficulty,
    String? sortBy,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    
    if (category != null) queryParams['category'] = category;
    if (tier != null) queryParams['tier'] = tier;
    if (difficulty != null) queryParams['difficulty'] = difficulty;
    if (sortBy != null) queryParams['sortBy'] = sortBy;

    final response = await _client.get(
      '/articles',
      queryParams: queryParams,
      requiresAuth: true,
    );

    // API returns: { data: { data: [...], pagination: {...} } } or { data: [...] }
    final responseData = response['data'] ?? {};
    
    // Handle nested structure or direct array
    List<dynamic> items;
    Map<String, dynamic> pagination;
    
    if (responseData is Map && responseData.containsKey('data')) {
      // Nested: { data: [...], pagination: {...} }
      items = responseData['data'] ?? [];
      pagination = responseData['pagination'] ?? {};
    } else if (responseData is List) {
      // Direct array
      items = responseData;
      pagination = {};
    } else {
      items = [];
      pagination = {};
    }
    
    return {
      'articles': items
          .where((e) => e != null)
          .map((e) => HealthArticle.fromJson(e as Map<String, dynamic>))
          .toList(),
      'total': pagination['total'] ?? items.length,
      'page': pagination['page'] ?? page,
      'totalPages': pagination['totalPages'] ?? 1,
    };
  }

  /// Trigger content refresh/generation (pull-to-refresh style)
  /// This tells the server to generate new content in background
  Future<Map<String, dynamic>> refreshContent({String? category}) async {
    String path = '/articles/refresh';
    if (category != null) {
      path = '$path?category=$category';
    }

    final response = await _client.post(
      path,
      requiresAuth: true,
    );

    return {
      'status': response['data']?['status'] as String? ?? 'unknown',
      'message': response['data']?['message'] as String? ?? '',
    };
  }

  /// Get article by ID
  Future<HealthArticle> getArticleById(String id) async {
    final response = await _client.get(
      '/articles/$id',
      requiresAuth: true,
    );
    return HealthArticle.fromJson(response['data']);
  }

  /// Get article by slug
  Future<HealthArticle> getArticleBySlug(String slug) async {
    final response = await _client.get(
      '/articles/slug/$slug',
      requiresAuth: true,
    );
    return HealthArticle.fromJson(response['data']);
  }

  /// Get personalized recommendations
  Future<List<HealthArticle>> getRecommendations({int limit = 5}) async {
    final response = await _client.get(
      '/articles/recommendations',
      queryParams: {'limit': limit.toString()},
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => HealthArticle.fromJson(e['article']))
        .toList();
  }

  /// Get trending articles
  Future<List<HealthArticle>> getTrendingArticles({
    String period = 'week',
    int limit = 10,
  }) async {
    final response = await _client.get(
      '/articles/trending',
      queryParams: {
        'period': period,
        'limit': limit.toString(),
      },
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => HealthArticle.fromJson(e))
        .toList();
  }

  /// Get related articles
  Future<List<HealthArticle>> getRelatedArticles(String articleId) async {
    final response = await _client.get(
      '/articles/$articleId/related',
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => HealthArticle.fromJson(e))
        .toList();
  }

  /// Track article reading
  Future<void> trackReading(
    String articleId, {
    required int readDurationSeconds,
    required int scrollProgress,
    required bool completed,
  }) async {
    await _client.post(
      '/articles/$articleId/read',
      body: {
        'readDurationSeconds': readDurationSeconds,
        'scrollProgress': scrollProgress,
        'completed': completed,
      },
      requiresAuth: true,
    );
  }

  /// Save article
  Future<SavedArticle> saveArticle(String articleId, {String? notes}) async {
    final response = await _client.post(
      '/articles/$articleId/save',
      body: {'notes': notes},
      requiresAuth: true,
    );
    return SavedArticle.fromJson(response['data']);
  }

  /// Unsave article
  Future<void> unsaveArticle(String articleId) async {
    await _client.delete(
      '/articles/$articleId/save',
      requiresAuth: true,
    );
  }

  /// Get saved articles
  Future<List<SavedArticle>> getSavedArticles() async {
    final response = await _client.get(
      '/articles/saved',
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => SavedArticle.fromJson(e))
        .toList();
  }

  /// Get reading history
  Future<List<ArticleRead>> getReadingHistory({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _client.get(
      '/articles/history',
      queryParams: {
        'page': page.toString(),
        'limit': limit.toString(),
      },
      requiresAuth: true,
    );
    return (response['data']['items'] as List)
        .map((e) => ArticleRead.fromJson(e))
        .toList();
  }

  /// Get reading streak
  Future<ReadingStreak> getReadingStreak() async {
    final response = await _client.get(
      '/articles/streak',
      requiresAuth: true,
    );
    return ReadingStreak.fromJson(response['data']);
  }

  /// Share article (caregiver only)
  Future<SharedArticle> shareArticle(
    String articleId, {
    required String patientId,
    String? caregiverNote,
  }) async {
    final response = await _client.post(
      '/articles/$articleId/share',
      body: {
        'patientId': patientId,
        'caregiverNote': caregiverNote,
      },
      requiresAuth: true,
    );
    return SharedArticle.fromJson(response['data']);
  }

  /// Get shared articles sent (caregiver)
  Future<List<SharedArticle>> getSharedArticlesSent({String? patientId}) async {
    final queryParams = <String, String>{};
    if (patientId != null) queryParams['patientId'] = patientId;

    final response = await _client.get(
      '/articles/shared/sent',
      queryParams: queryParams,
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => SharedArticle.fromJson(e))
        .toList();
  }

  /// Get shared articles received (patient)
  Future<List<SharedArticle>> getSharedArticlesReceived() async {
    final response = await _client.get(
      '/articles/shared/received',
      requiresAuth: true,
    );
    return (response['data'] as List)
        .map((e) => SharedArticle.fromJson(e))
        .toList();
  }

  /// Search articles
  Future<Map<String, dynamic>> searchArticles({
    required String query,
    int page = 1,
    int limit = 10,
    String? category,
    String? difficulty,
  }) async {
    final queryParams = <String, String>{
      'q': query,
      'page': page.toString(),
      'limit': limit.toString(),
    };
    
    if (category != null) queryParams['category'] = category;
    if (difficulty != null) queryParams['difficulty'] = difficulty;

    final response = await _client.get(
      '/articles/search',
      queryParams: queryParams,
      requiresAuth: true,
    );

    return {
      'articles': (response['data']['items'] as List)
          .map((e) => HealthArticle.fromJson(e))
          .toList(),
      'total': response['data']['total'],
      'page': response['data']['page'],
      'totalPages': response['data']['totalPages'],
    };
  }
}
