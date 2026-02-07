import 'health_article.dart';

class SavedArticle {
  final String id;
  final String userId;
  final String articleId;
  final String? notes;
  final DateTime savedAt;
  final HealthArticle? article;

  SavedArticle({
    required this.id,
    required this.userId,
    required this.articleId,
    this.notes,
    required this.savedAt,
    this.article,
  });

  factory SavedArticle.fromJson(Map<String, dynamic> json) {
    return SavedArticle(
      id: json['id'] as String,
      userId: json['userId'] as String,
      articleId: json['articleId'] as String,
      notes: json['notes'] as String?,
      savedAt: DateTime.parse(json['savedAt'] as String),
      article: json['article'] != null
          ? HealthArticle.fromJson(json['article'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'articleId': articleId,
      'notes': notes,
      'savedAt': savedAt.toIso8601String(),
      'article': article?.toJson(),
    };
  }
}
