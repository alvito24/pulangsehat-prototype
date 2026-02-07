import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/health_article.dart';
import '../models/saved_article.dart';
import '../models/shared_article.dart';
import '../models/reading_streak.dart';
import '../services/article_service.dart';
import '../services/notification_service.dart';

class ArticleProvider with ChangeNotifier {
  final ArticleService _articleService = ArticleService();
  final NotificationService _notificationService = NotificationService();

  // State
  List<HealthArticle> _articles = [];
  List<HealthArticle> _recommendations = [];
  List<HealthArticle> _trendingArticles = [];
  List<SavedArticle> _savedArticles = [];
  List<SharedArticle> _sharedArticles = [];
  ReadingStreak? _readingStreak;
  
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isGenerating = false; // Real-time generation indicator
  String? _error;
  String? _generatingCategory;
  Timer? _generatingTimeout; // Timeout to auto-reset isGenerating
  DateTime? _generatingStartTime; // Track when generation started
  
  int _currentPage = 1;
  int _totalPages = 1;
  bool _hasMore = true;

  // Cache
  final Map<String, HealthArticle> _articleCache = {};
  
  // Stream subscriptions
  StreamSubscription? _generatingSub;
  StreamSubscription? _generatedSub;
  StreamSubscription? _completeSub;
  StreamSubscription? _errorSub;
  StreamSubscription? _articlesDataSub;
  StreamSubscription? _recommendationsSub;
  StreamSubscription? _trendingSub;

  ArticleProvider() {
    _initWebSocketListeners();
    // Reset any stale generating state on init
    _resetGeneratingStateIfStale();
  }
  
  void _resetGeneratingStateIfStale() {
    // If generating state is true but no recent start time, reset it
    if (_isGenerating && _generatingStartTime == null) {
      debugPrint('[ArticleProvider] 🔄 Resetting stale generating state on init');
      _isGenerating = false;
      _generatingCategory = null;
    }
  }
  
  void _initWebSocketListeners() {
    debugPrint('[ArticleProvider] 🔌 Initializing WebSocket listeners...');
    
    // Article generation events
    _generatingSub = _notificationService.onArticleGenerating.listen((data) {
      debugPrint('[ArticleProvider] 🔄 Generation started: $data');
      _isGenerating = true;
      _generatingCategory = data['category'];
      _generatingStartTime = DateTime.now();
      notifyListeners();
      
      // Set timeout to auto-reset after 2 seconds (in case complete event is missed)
      _generatingTimeout?.cancel();
      _generatingTimeout = Timer(const Duration(seconds: 2), () {
        debugPrint('[ArticleProvider] ⏰ Generation timeout - auto-resetting (no complete event received)');
        _isGenerating = false;
        _generatingCategory = null;
        _generatingStartTime = null;
        notifyListeners();
      });
    });
    
    _generatedSub = _notificationService.onArticleGenerated.listen((data) {
      debugPrint('[ArticleProvider] ✨ New article generated');
      final articleData = data['article'];
      if (articleData != null) {
        try {
          final article = HealthArticle.fromJson(Map<String, dynamic>.from(articleData));
          // Add to beginning of list
          _articles.insert(0, article);
          _articleCache[article.id] = article;
          notifyListeners();
        } catch (e) {
          debugPrint('[ArticleProvider] ❌ Error parsing generated article: $e');
        }
      }
    });
    
    _completeSub = _notificationService.onArticleComplete.listen((data) {
      debugPrint('[ArticleProvider] ✅ Generation complete: $data');
      _generatingTimeout?.cancel();
      _isGenerating = false;
      _generatingCategory = null;
      _generatingStartTime = null;
      notifyListeners();
    });
    
    _errorSub = _notificationService.onArticleError.listen((error) {
      debugPrint('[ArticleProvider] ❌ Error: $error');
      _generatingTimeout?.cancel();
      _isGenerating = false;
      _generatingCategory = null;
      _generatingStartTime = null;
      _error = error;
      _isLoading = false;
      notifyListeners();
    });

    // Article data streams (WebSocket-based fetching)
    _articlesDataSub = _notificationService.onArticlesData.listen((data) {
      debugPrint('[ArticleProvider] 📚 articles:data received');
      _handleArticlesData(data);
    });

    _recommendationsSub = _notificationService.onArticlesRecommendations.listen((data) {
      debugPrint('[ArticleProvider] 🎯 recommendations:data received');
      _handleRecommendationsData(data);
    });

    _trendingSub = _notificationService.onArticlesTrending.listen((data) {
      debugPrint('[ArticleProvider] 📈 trending:data received');
      _handleTrendingData(data);
    });
  }

  void _handleArticlesData(Map<String, dynamic> data) {
    try {
      final articlesData = data['data'] as List<dynamic>? ?? [];
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};
      
      final articles = articlesData
          .where((e) => e != null)
          .map((e) => HealthArticle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      
      if (_currentPage == 1) {
        _articles = articles;
      } else {
        _articles.addAll(articles);
      }

      // Cache articles
      for (var article in articles) {
        _articleCache[article.id] = article;
      }

      _totalPages = pagination['totalPages'] ?? 1;
      _hasMore = pagination['hasMore'] ?? false;
      _currentPage = (pagination['page'] ?? _currentPage) + 1;
      
      debugPrint('[ArticleProvider] 📚 Loaded ${articles.length} articles, total: ${_articles.length}');
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Error parsing articles: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  void _handleRecommendationsData(Map<String, dynamic> data) {
    try {
      final recommendationsData = data['data'] as List<dynamic>? ?? [];
      
      _recommendations = recommendationsData
          .where((e) => e != null)
          .map((e) {
            final item = Map<String, dynamic>.from(e);
            return HealthArticle.fromJson(Map<String, dynamic>.from(item['article'] ?? item));
          })
          .toList();
      
      debugPrint('[ArticleProvider] 🎯 Loaded ${_recommendations.length} recommendations');
      notifyListeners();
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Error parsing recommendations: $e');
    }
  }

  void _handleTrendingData(Map<String, dynamic> data) {
    try {
      final trendingData = data['data'] as List<dynamic>? ?? [];
      
      _trendingArticles = trendingData
          .where((e) => e != null)
          .map((e) => HealthArticle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      
      debugPrint('[ArticleProvider] 📈 Loaded ${_trendingArticles.length} trending articles');
      notifyListeners();
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Error parsing trending: $e');
    }
  }

  // Getters
  List<HealthArticle> get articles => _articles;
  List<HealthArticle> get recommendations => _recommendations;
  List<HealthArticle> get trendingArticles => _trendingArticles;
  List<SavedArticle> get savedArticles => _savedArticles;
  List<SharedArticle> get sharedArticles => _sharedArticles;
  ReadingStreak? get readingStreak => _readingStreak;
  
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isGenerating => _isGenerating;
  String? get generatingCategory => _generatingCategory;
  String? get error => _error;
  bool get hasMore => _hasMore;
  
  @override
  void dispose() {
    debugPrint('[ArticleProvider] 🔌 Disposing subscriptions...');
    _generatingTimeout?.cancel();
    _generatingSub?.cancel();
    _generatedSub?.cancel();
    _completeSub?.cancel();
    _errorSub?.cancel();
    _articlesDataSub?.cancel();
    _recommendationsSub?.cancel();
    _trendingSub?.cancel();
    super.dispose();
  }

  /// Manually reset generating state (useful for debugging or error recovery)
  void resetGeneratingState() {
    debugPrint('[ArticleProvider] 🔄 Manually resetting generating state');
    _generatingTimeout?.cancel();
    _isGenerating = false;
    _generatingCategory = null;
    _generatingStartTime = null;
    notifyListeners();
  }
  
  /// Check if generating state is stale (older than 2 seconds)
  bool get isGeneratingStale {
    if (!_isGenerating || _generatingStartTime == null) return false;
    final elapsed = DateTime.now().difference(_generatingStartTime!);
    return elapsed.inSeconds > 2;
  }

  /// Load articles with filters
  Future<void> loadArticles({
    String? category,
    String? tier,
    String? difficulty,
    String? sortBy,
    bool refresh = false,
  }) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      _articles = [];
      // Reset generating state on refresh
      _generatingTimeout?.cancel();
      _isGenerating = false;
      _generatingCategory = null;
      _generatingStartTime = null;
    }

    if (_isLoading || _isLoadingMore || !_hasMore) return;

    if (_currentPage == 1) {
      _isLoading = true;
    } else {
      _isLoadingMore = true;
    }
    _error = null;
    notifyListeners();

    try {
      final result = await _articleService.getArticles(
        page: _currentPage,
        limit: 10,
        category: category,
        tier: tier,
        difficulty: difficulty,
        sortBy: sortBy,
      );

      final newArticles = result['articles'] as List<HealthArticle>;
      
      if (_currentPage == 1) {
        _articles = newArticles;
      } else {
        _articles.addAll(newArticles);
      }

      // Cache articles
      for (var article in newArticles) {
        _articleCache[article.id] = article;
      }

      _totalPages = result['totalPages'];
      _hasMore = _currentPage < _totalPages;
      _currentPage++;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Load articles via WebSocket (preferred method) with HTTP fallback
  /// Uses cache ONLY when offline (socket not connected)
  void loadArticlesViaSocket({
    String? category,
    String? difficulty,
    bool refresh = false,
  }) {
    debugPrint('[ArticleProvider] 📚 loadArticlesViaSocket called, refresh=$refresh');
    
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
      _articles = [];
      // Clear cache on refresh to force fresh data
      _articleCache.clear();
      debugPrint('[ArticleProvider] 🗑️ Cache cleared on refresh');
      // Reset generating state on refresh
      _generatingTimeout?.cancel();
      _isGenerating = false;
      _generatingCategory = null;
      _generatingStartTime = null;
      debugPrint('[ArticleProvider] 🔄 Reset generating state on refresh');
    }

    if (_isLoading || _isLoadingMore || !_hasMore) {
      debugPrint('[ArticleProvider] ⏳ Already loading or no more data');
      return;
    }

    if (_currentPage == 1) {
      _isLoading = true;
    } else {
      _isLoadingMore = true;
    }
    _error = null;
    notifyListeners();

    // Check if socket is connected
    final socket = _notificationService.socket;
    if (socket != null && socket.connected) {
      // Use WebSocket - fetch fresh content from server
      debugPrint('[ArticleProvider] 🔌 Socket connected, fetching FRESH content from server');
      _notificationService.fetchArticles(
        page: _currentPage,
        limit: 10,
        category: category,
        difficulty: difficulty,
      );
    } else {
      // Offline - use cache if available, otherwise try HTTP
      debugPrint('[ArticleProvider] 📴 Socket not connected (offline mode)');
      if (_articles.isEmpty && _articleCache.isNotEmpty) {
        debugPrint('[ArticleProvider] 💾 Using cached articles (offline mode)');
        _articles = _articleCache.values.toList();
        _isLoading = false;
        _isLoadingMore = false;
        notifyListeners();
      } else {
        // Try HTTP as fallback
        debugPrint('[ArticleProvider] 🌐 Attempting HTTP fallback');
        _loadArticlesViaHttp(category: category, difficulty: difficulty);
      }
    }
  }

  /// Internal method to load articles via HTTP API
  Future<void> _loadArticlesViaHttp({String? category, String? difficulty}) async {
    try {
      final result = await _articleService.getArticles(
        page: _currentPage,
        limit: 10,
        category: category,
        difficulty: difficulty,
      );

      final newArticles = result['articles'] as List<HealthArticle>;
      
      if (_currentPage == 1) {
        _articles = newArticles;
      } else {
        _articles.addAll(newArticles);
      }

      // Cache articles
      for (var article in newArticles) {
        _articleCache[article.id] = article;
      }

      _totalPages = result['totalPages'] ?? 1;
      _hasMore = _currentPage < _totalPages;
      _currentPage++;
      
      debugPrint('[ArticleProvider] 🌐 HTTP loaded ${newArticles.length} articles');
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ HTTP error: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Refresh content via WebSocket - triggers server-side AI generation
  /// ALWAYS fetches fresh content from server, never uses cache
  Future<void> refreshContentViaSocket({String? category}) async {
    debugPrint('[ArticleProvider] 🔄 refreshContentViaSocket called - fetching FRESH content');
    _isLoading = true;
    _error = null;
    _currentPage = 1;
    _hasMore = true;
    _articles = [];
    
    // Clear cache on refresh to force fresh data
    _articleCache.clear();
    debugPrint('[ArticleProvider] 🗑️ Cache cleared - will fetch fresh content only');
    
    notifyListeners();

    // Check if socket is connected
    final socket = _notificationService.socket;
    if (socket != null && socket.connected) {
      // Use WebSocket - fetch fresh content
      debugPrint('[ArticleProvider] 🔌 Refresh via WebSocket - requesting fresh content');
      _notificationService.refreshArticles(category: category);
      _notificationService.fetchArticles(page: 1, limit: 10, category: category);
      
      // Wait for data to arrive (with timeout)
      await Future.delayed(const Duration(seconds: 2));
    } else {
      // Fallback to HTTP - fetch fresh content
      debugPrint('[ArticleProvider] 🌐 Refresh via HTTP fallback - requesting fresh content');
      await _loadArticlesViaHttp(category: category);
    }
  }

  /// Trigger server-side article generation via WebSocket
  void triggerGeneration({String? category}) {
    debugPrint('[ArticleProvider] 🔄 triggerGeneration called');
    final socket = _notificationService.socket;
    if (socket != null && socket.connected) {
      _notificationService.refreshArticles(category: category);
    }
    // If socket not connected, generation will happen on next HTTP request
  }

  /// Load recommendations via WebSocket with HTTP fallback
  Future<void> loadRecommendations({int limit = 5}) async {
    debugPrint('[ArticleProvider] 🎯 loadRecommendations called');
    final socket = _notificationService.socket;
    if (socket != null && socket.connected) {
      _notificationService.fetchRecommendations(limit: limit);
      // Wait for data to arrive
      await Future.delayed(const Duration(milliseconds: 500));
    } else {
      // Fallback to HTTP
      debugPrint('[ArticleProvider] 🌐 Recommendations fallback to HTTP');
      await _loadRecommendationsViaHttp(limit: limit);
    }
  }
  
  Future<void> _loadRecommendationsViaHttp({int limit = 5}) async {
    try {
      _recommendations = await _articleService.getRecommendations(limit: limit);
      for (var article in _recommendations) {
        _articleCache[article.id] = article;
      }
      debugPrint('[ArticleProvider] 🌐 HTTP loaded ${_recommendations.length} recommendations');
      notifyListeners();
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Recommendations HTTP error: $e');
    }
  }

  /// Load trending articles via WebSocket with HTTP fallback
  Future<void> loadTrendingArticles({int limit = 5}) async {
    debugPrint('[ArticleProvider] 📈 loadTrendingArticles called');
    final socket = _notificationService.socket;
    if (socket != null && socket.connected) {
      _notificationService.fetchTrending(limit: limit);
      // Wait for data to arrive
      await Future.delayed(const Duration(milliseconds: 500));
    } else {
      // Fallback to HTTP
      debugPrint('[ArticleProvider] 🌐 Trending fallback to HTTP');
      await _loadTrendingViaHttp(limit: limit);
    }
  }
  
  Future<void> _loadTrendingViaHttp({int limit = 5}) async {
    try {
      _trendingArticles = await _articleService.getTrendingArticles();
      for (var article in _trendingArticles) {
        _articleCache[article.id] = article;
      }
      debugPrint('[ArticleProvider] 🌐 HTTP loaded ${_trendingArticles.length} trending');
      notifyListeners();
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Trending HTTP error: $e');
    }
  }

  /// Get article by ID (with caching)
  /// Get article by ID
  /// When online: Always fetch fresh from server
  /// When offline: Use cache as fallback
  Future<HealthArticle> getArticleById(String id) async {
    try {
      // Always try to fetch fresh from server first
      debugPrint('[ArticleProvider] 🔍 Fetching article $id from server');
      final article = await _articleService.getArticleById(id);
      _articleCache[id] = article;
      return article;
    } catch (e) {
      // If fetch fails (offline), use cache as fallback
      debugPrint('[ArticleProvider] ⚠️ Failed to fetch from server: $e');
      if (_articleCache.containsKey(id)) {
        debugPrint('[ArticleProvider] 💾 Using cached article (offline fallback)');
        return _articleCache[id]!;
      }
      // No cache available, rethrow error
      debugPrint('[ArticleProvider] ❌ No cache available for article $id');
      rethrow;
    }
  }

  /// Load saved articles
  Future<void> loadSavedArticles() async {
    try {
      _savedArticles = await _articleService.getSavedArticles();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading saved articles: $e');
    }
  }

  /// Save article
  Future<void> saveArticle(String articleId, {String? notes}) async {
    try {
      final savedArticle = await _articleService.saveArticle(articleId, notes: notes);
      _savedArticles.insert(0, savedArticle);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  /// Unsave article
  Future<void> unsaveArticle(String articleId) async {
    try {
      await _articleService.unsaveArticle(articleId);
      _savedArticles.removeWhere((sa) => sa.articleId == articleId);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  /// Check if article is saved
  bool isArticleSaved(String articleId) {
    return _savedArticles.any((sa) => sa.articleId == articleId);
  }

  /// Share article (caregiver only)
  Future<void> shareArticle(
    String articleId, {
    required String patientId,
    String? caregiverNote,
  }) async {
    try {
      final sharedArticle = await _articleService.shareArticle(
        articleId,
        patientId: patientId,
        caregiverNote: caregiverNote,
      );
      debugPrint('[ArticleProvider] ✅ Article shared successfully');
    } catch (e) {
      debugPrint('[ArticleProvider] ❌ Error sharing article: $e');
      rethrow;
    }
  }

  /// Load shared articles (patient)
  Future<void> loadSharedArticles() async {
    try {
      _sharedArticles = await _articleService.getSharedArticlesReceived();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading shared articles: $e');
    }
  }

  /// Load reading streak
  Future<void> loadReadingStreak() async {
    try {
      _readingStreak = await _articleService.getReadingStreak();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading reading streak: $e');
    }
  }

  /// Track reading
  Future<void> trackReading(
    String articleId, {
    required int readDurationSeconds,
    required int scrollProgress,
    required bool completed,
  }) async {
    try {
      await _articleService.trackReading(
        articleId,
        readDurationSeconds: readDurationSeconds,
        scrollProgress: scrollProgress,
        completed: completed,
      );
      
      // Reload streak if completed
      if (completed) {
        await loadReadingStreak();
      }
    } catch (e) {
      debugPrint('Error tracking reading: $e');
    }
  }

  /// Search articles
  Future<List<HealthArticle>> searchArticles(
    String query, {
    String? category,
    String? difficulty,
  }) async {
    try {
      final result = await _articleService.searchArticles(
        query: query,
        category: category,
        difficulty: difficulty,
      );
      return result['articles'] as List<HealthArticle>;
    } catch (e) {
      debugPrint('Error searching articles: $e');
      return [];
    }
  }

  /// Clear cache
  void clearCache() {
    _articleCache.clear();
  }

  /// Reset state
  void reset() {
    _articles = [];
    _recommendations = [];
    _trendingArticles = [];
    _savedArticles = [];
    _sharedArticles = [];
    _readingStreak = null;
    _isLoading = false;
    _isLoadingMore = false;
    _error = null;
    _currentPage = 1;
    _totalPages = 1;
    _hasMore = true;
    _articleCache.clear();
    notifyListeners();
  }
}
