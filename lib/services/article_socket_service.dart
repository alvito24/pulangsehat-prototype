import 'dart:async';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

/// Manages all article-related WebSocket events.
/// Extracted from NotificationService to follow Single Responsibility Principle.
class ArticleSocketService {
  final _articleGeneratingController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleGenerating => _articleGeneratingController.stream;

  final _articleGeneratedController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleGenerated => _articleGeneratedController.stream;

  final _articleCompleteController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticleComplete => _articleCompleteController.stream;

  final _articleErrorController = StreamController<String>.broadcast();
  Stream<String> get onArticleError => _articleErrorController.stream;

  final _articlesDataController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesData => _articlesDataController.stream;

  final _articlesRecommendationsController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesRecommendations => _articlesRecommendationsController.stream;

  final _articlesTrendingController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onArticlesTrending => _articlesTrendingController.stream;

  /// Register all article-related socket listeners.
  void registerListeners(IO.Socket socket) {
    socket.on('article:generating', (data) {
      debugPrint('[ArticleSocketService] Article generation started');
      _articleGeneratingController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('article:generated', (data) {
      debugPrint('[ArticleSocketService] New article generated');
      _articleGeneratedController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('article:complete', (data) {
      debugPrint('[ArticleSocketService] Article generation complete');
      _articleCompleteController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('article:error', (data) {
      debugPrint('[ArticleSocketService] Article generation error: $data');
      _articleErrorController.add(data?['message']?.toString() ?? 'Unknown error');
    });

    socket.on('articles:data', (data) {
      _articlesDataController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('articles:recommendations:data', (data) {
      _articlesRecommendationsController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('articles:trending:data', (data) {
      _articlesTrendingController.add(Map<String, dynamic>.from(data ?? {}));
    });

    socket.on('articles:error', (data) {
      _articleErrorController.add(data?['message']?.toString() ?? 'Unknown error');
    });
  }

  /// Emit articles:fetch to get articles list via WebSocket
  void fetchArticles(IO.Socket socket, {int page = 1, int limit = 10, String? category, String? difficulty}) {
    if (!socket.connected) return;
    socket.emit('articles:fetch', {
      'page': page,
      'limit': limit,
      if (category != null) 'category': category,
      if (difficulty != null) 'difficulty': difficulty,
    });
  }

  /// Emit articles:recommendations to get recommendations via WebSocket
  void fetchRecommendations(IO.Socket socket, {int limit = 5}) {
    if (!socket.connected) return;
    socket.emit('articles:recommendations', {'limit': limit});
  }

  /// Emit articles:trending to get trending articles via WebSocket
  void fetchTrending(IO.Socket socket, {int limit = 5}) {
    if (!socket.connected) return;
    socket.emit('articles:trending', {'limit': limit});
  }

  /// Emit articles:refresh to trigger article generation via WebSocket
  void refreshArticles(IO.Socket socket, {String? category}) {
    if (!socket.connected) return;
    socket.emit('articles:refresh', {
      if (category != null) 'category': category,
    });
  }

  void dispose() {
    _articleGeneratingController.close();
    _articleGeneratedController.close();
    _articleCompleteController.close();
    _articleErrorController.close();
    _articlesDataController.close();
    _articlesRecommendationsController.close();
    _articlesTrendingController.close();
  }
}
