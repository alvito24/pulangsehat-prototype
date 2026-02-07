class ArticleRead {
  final String id;
  final String userId;
  final String articleId;
  final int readDurationSeconds;
  final int scrollProgress;
  final bool completed;
  final DateTime readAt;

  ArticleRead({
    required this.id,
    required this.userId,
    required this.articleId,
    required this.readDurationSeconds,
    required this.scrollProgress,
    required this.completed,
    required this.readAt,
  });

  factory ArticleRead.fromJson(Map<String, dynamic> json) {
    return ArticleRead(
      id: json['id'] as String,
      userId: json['userId'] as String,
      articleId: json['articleId'] as String,
      readDurationSeconds: json['readDurationSeconds'] as int,
      scrollProgress: json['scrollProgress'] as int,
      completed: json['completed'] as bool,
      readAt: DateTime.parse(json['readAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'articleId': articleId,
      'readDurationSeconds': readDurationSeconds,
      'scrollProgress': scrollProgress,
      'completed': completed,
      'readAt': readAt.toIso8601String(),
    };
  }
}
