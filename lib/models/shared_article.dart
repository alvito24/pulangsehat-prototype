import 'health_article.dart';

class SharedArticle {
  final String id;
  final String articleId;
  final String caregiverId;
  final String patientId;
  final String? caregiverNote;
  final DateTime? viewedAt;
  final DateTime? readAt;
  final DateTime sharedAt;
  final HealthArticle? article;
  final String? caregiverName;
  final String? patientName;

  SharedArticle({
    required this.id,
    required this.articleId,
    required this.caregiverId,
    required this.patientId,
    this.caregiverNote,
    this.viewedAt,
    this.readAt,
    required this.sharedAt,
    this.article,
    this.caregiverName,
    this.patientName,
  });

  factory SharedArticle.fromJson(Map<String, dynamic> json) {
    return SharedArticle(
      id: json['id']?.toString() ?? '',
      articleId: json['articleId']?.toString() ?? '',
      caregiverId: json['caregiverId']?.toString() ?? '',
      patientId: json['patientId']?.toString() ?? '',
      caregiverNote: json['caregiverNote']?.toString(),
      caregiverName: json['caregiverName']?.toString(),
      patientName: json['patientName']?.toString(),
      viewedAt: json['viewedAt'] != null
          ? DateTime.tryParse(json['viewedAt'].toString())
          : null,
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'].toString())
          : null,
      sharedAt: json['sharedAt'] != null
          ? DateTime.tryParse(json['sharedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      article: json['article'] != null
          ? HealthArticle.fromJson(json['article'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'articleId': articleId,
      'caregiverId': caregiverId,
      'patientId': patientId,
      'caregiverNote': caregiverNote,
      'caregiverName': caregiverName,
      'patientName': patientName,
      'viewedAt': viewedAt?.toIso8601String(),
      'readAt': readAt?.toIso8601String(),
      'sharedAt': sharedAt.toIso8601String(),
      'article': article?.toJson(),
    };
  }

  bool get isUnread => readAt == null;
  bool get isViewed => viewedAt != null;
}
