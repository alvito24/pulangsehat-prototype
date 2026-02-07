class ReadingStreak {
  final String? id;
  final String? userId;
  final int currentStreak;
  final int longestStreak;
  final int totalArticlesRead;
  final DateTime? lastReadDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ReadingStreak({
    this.id,
    this.userId,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalArticlesRead,
    this.lastReadDate,
    this.createdAt,
    this.updatedAt,
  });

  factory ReadingStreak.fromJson(Map<String, dynamic> json) {
    return ReadingStreak(
      id: json['id'] as String?,
      userId: json['userId'] as String?,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      totalArticlesRead: (json['totalArticlesRead'] as num?)?.toInt() ?? 0,
      lastReadDate: json['lastReadDate'] != null
          ? DateTime.tryParse(json['lastReadDate'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalArticlesRead': totalArticlesRead,
      'lastReadDate': lastReadDate?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  bool get hasActiveStreak => currentStreak > 0;
  bool get isNewRecord => currentStreak == longestStreak && currentStreak > 0;
}

