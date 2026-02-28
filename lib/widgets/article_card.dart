import 'package:flutter/material.dart';
import '../models/health_article.dart';
import 'difficulty_badge.dart';
import 'category_badge.dart';

class ArticleCard extends StatelessWidget {
  final HealthArticle article;
  final VoidCallback onTap;
  final VoidCallback? onBookmark;
  final VoidCallback? onCreateTask;
  final bool isBookmarked;
  final String? subtitle;
  final bool showBadge;
  final String? badgeText;
  final bool showReadCount;

  const ArticleCard({
    Key? key,
    required this.article,
    required this.onTap,
    this.onBookmark,
    this.onCreateTask,
    this.isBookmarked = false,
    this.subtitle,
    this.showBadge = false,
    this.badgeText,
    this.showReadCount = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    
    // Use theme-aware colors for better readability
    final secondaryTextColor = colorScheme.onSurfaceVariant;
    final metaTextColor = colorScheme.onSurface.withOpacity(0.7);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Featured Image
              if (article.featuredImage != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    article.featuredImage!,
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 80,
                        height: 80,
                        color: colorScheme.surfaceContainerHighest,
                        child: Icon(Icons.article, color: colorScheme.onSurfaceVariant),
                      );
                    },
                  ),
                ),
              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      article.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Excerpt
                    Text(
                      article.excerpt,
                      style: textTheme.bodySmall?.copyWith(
                        color: secondaryTextColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Subtitle (if provided)
                    if (subtitle != null) ...[
                      Text(
                        subtitle!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.primary,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Badges and Meta
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        CategoryBadge(category: article.category),
                        DifficultyBadge(difficulty: article.difficulty),
                        if (showBadge && badgeText != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.error,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              badgeText!,
                              style: TextStyle(
                                color: colorScheme.onError,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (showReadCount)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.visibility,
                                  size: 14, color: metaTextColor),
                              const SizedBox(width: 4),
                              Text(
                                '${article.readCount}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: metaTextColor,
                                ),
                              ),
                            ],
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.access_time,
                                size: 14, color: metaTextColor),
                            const SizedBox(width: 4),
                            Text(
                              '${article.readTimeMinutes} menit',
                              style: TextStyle(
                                fontSize: 12,
                                color: metaTextColor,
                              ),
                            ),
                          ],
                        ),
                        if (article.sources.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified,
                                  size: 14, color: Colors.green[600]),
                              const SizedBox(width: 4),
                              Text(
                                '${article.sources.length} sumber',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: metaTextColor,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    
                    // Action Buttons (if callbacks provided)
                    if (onBookmark != null || onCreateTask != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (onBookmark != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onBookmark,
                                icon: Icon(
                                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                                  size: 16,
                                ),
                                label: Text(
                                  isBookmarked ? 'Tersimpan' : 'Simpan',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  minimumSize: const Size(0, 32),
                                  side: BorderSide(
                                    color: isBookmarked ? Colors.green : Colors.grey,
                                  ),
                                  foregroundColor: isBookmarked ? Colors.green : Colors.grey[700],
                                ),
                              ),
                            ),
                          if (onBookmark != null && onCreateTask != null)
                            const SizedBox(width: 8),
                          if (onCreateTask != null)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: onCreateTask,
                                icon: const Icon(Icons.add_task, size: 16),
                                label: const Text('Buat Tugas', style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                  minimumSize: const Size(0, 32),
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
