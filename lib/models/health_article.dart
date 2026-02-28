class HealthArticle {
  final String id;
  final String title;
  final String slug;
  final String content;
  final String summary; // API uses 'summary' not 'excerpt'
  final String? featuredImage;
  final String category;
  final String tier;
  final String difficultyLevel; // API uses 'difficultyLevel' not 'difficulty'
  final List<String> tags;
  final List<String> keyTakeaways;
  final List<ArticleSource> sources;
  final int estimatedReadTime; // API uses 'estimatedReadTime' not 'readTimeMinutes'
  final int viewCount;
  final int readCount;
  final String status;
  final DateTime? publishedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? reviewedBy;
  final DateTime? lastReviewedAt;
  final bool isAiGenerated;

  HealthArticle({
    required this.id,
    required this.title,
    required this.slug,
    required this.content,
    required this.summary,
    this.featuredImage,
    required this.category,
    required this.tier,
    required this.difficultyLevel,
    required this.tags,
    required this.keyTakeaways,
    required this.sources,
    required this.estimatedReadTime,
    required this.viewCount,
    required this.readCount,
    required this.status,
    this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
    this.reviewedBy,
    this.lastReviewedAt,
    required this.isAiGenerated,
  });

  // Convenience getters for backwards compatibility
  String get excerpt => summary;
  String get difficulty => difficultyLevel;
  int get readTimeMinutes => estimatedReadTime;
  String? get imageUrl => featuredImage;
  
  // Review status based on reviewedBy field
  String? get reviewStatus {
    if (reviewedBy != null) {
      return 'REVIEWED';
    }
    if (isAiGenerated) {
      return 'AI_GENERATED';
    }
    return null;
  }

  factory HealthArticle.fromJson(Map<String, dynamic> json) {
    // Parse sources - can be null or a list, items might be null
    List<ArticleSource> sourcesList = [];
    if (json['sources'] != null && json['sources'] is List) {
      sourcesList = (json['sources'] as List<dynamic>)
          .where((e) => e != null && e is Map<String, dynamic>)
          .map((e) => ArticleSource.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Parse keyTakeaways - can be null or a list, items might be null
    List<String> keyTakeawaysList = [];
    if (json['keyTakeaways'] != null && json['keyTakeaways'] is List) {
      keyTakeawaysList = (json['keyTakeaways'] as List<dynamic>)
          .where((e) => e != null)
          .map((e) => e.toString())
          .toList();
    }

    // Parse tags - can be null or a list, items might be null
    List<String> tagsList = [];
    if (json['tags'] != null && json['tags'] is List) {
      tagsList = (json['tags'] as List<dynamic>)
          .where((e) => e != null)
          .map((e) => e.toString())
          .toList();
    }

    return HealthArticle(
      id: json['id'] as String,
      title: json['title'] as String,
      slug: json['slug'] as String,
      content: json['content'] as String,
      summary: json['summary'] as String,
      featuredImage: json['featuredImage'] as String?,
      category: json['category'] as String,
      tier: json['tier'] as String,
      difficultyLevel: json['difficultyLevel'] as String,
      tags: tagsList,
      keyTakeaways: keyTakeawaysList,
      sources: sourcesList,
      estimatedReadTime: json['estimatedReadTime'] as int,
      viewCount: json['viewCount'] as int? ?? 0,
      readCount: json['readCount'] as int? ?? 0,
      status: json['status'] as String,
      publishedAt: json['publishedAt'] != null
          ? DateTime.parse(json['publishedAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      reviewedBy: json['reviewedBy'] as String?,
      lastReviewedAt: json['lastReviewedAt'] != null
          ? DateTime.parse(json['lastReviewedAt'] as String)
          : null,
      isAiGenerated: json['isAiGenerated'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'slug': slug,
      'content': content,
      'summary': summary,
      'featuredImage': featuredImage,
      'category': category,
      'tier': tier,
      'difficultyLevel': difficultyLevel,
      'tags': tags,
      'keyTakeaways': keyTakeaways,
      'sources': sources.map((s) => s.toJson()).toList(),
      'estimatedReadTime': estimatedReadTime,
      'viewCount': viewCount,
      'readCount': readCount,
      'status': status,
      'publishedAt': publishedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'reviewedBy': reviewedBy,
      'lastReviewedAt': lastReviewedAt?.toIso8601String(),
      'isAiGenerated': isAiGenerated,
    };
  }
}

class ArticleSource {
  final String title;
  final String url;
  final String organization;

  ArticleSource({
    required this.title,
    required this.url,
    required this.organization,
  });

  factory ArticleSource.fromJson(Map<String, dynamic> json) {
    return ArticleSource(
      title: json['title'] as String,
      url: json['url'] as String,
      organization: json['organization'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'url': url,
      'organization': organization,
    };
  }
}
