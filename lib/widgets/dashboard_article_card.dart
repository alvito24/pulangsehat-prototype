import 'package:flutter/material.dart';
import '../models/health_article.dart';
import '../widgets/difficulty_badge.dart';
import '../widgets/category_badge.dart';
import '../widgets/trust_indicator_badge.dart';
import '../core/theme.dart';

class DashboardArticleCard extends StatelessWidget {
  final HealthArticle article;
  final VoidCallback? onTap;
  final VoidCallback? onBookmark;
  final VoidCallback? onCreateTask;
  final VoidCallback? onShare;
  final bool isBookmarked;
  final bool showShareButton;
  final String? recommendationReason;

  const DashboardArticleCard({
    super.key,
    required this.article,
    this.onTap,
    this.onBookmark,
    this.onCreateTask,
    this.onShare,
    this.isBookmarked = false,
    this.showShareButton = false,
    this.recommendationReason,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image placeholder
            _buildPlaceholder(),
            
            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    article.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  
                  // Badges
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      CategoryBadge(category: article.category),
                      DifficultyBadge(difficulty: article.difficulty),
                      if (article.sources.isNotEmpty)
                        TrustIndicatorBadge(sourceCount: article.sources.length),
                    ],
                  ),
                  
                  // Recommendation reason
                  if (recommendationReason != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lightbulb, size: 12, color: Colors.blue[700]),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              recommendationReason!,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue[900],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 8),
                  
                  // Meta info
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 12, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${article.readTimeMinutes} menit',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      const Spacer(),
                      Text(
                        '${article.readCount} dibaca',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  
                  // Action buttons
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
                            label: const Text('Simpan', style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                        ),
                      
                      if (onBookmark != null && onCreateTask != null)
                        const SizedBox(width: 8),
                      
                      if (onCreateTask != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onCreateTask,
                            icon: const Icon(Icons.add_task, size: 16),
                            label: const Text('Buat Tugas', style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                        ),
                      
                      if (showShareButton && onShare != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onShare,
                            icon: const Icon(Icons.share, size: 16),
                            label: const Text('Bagikan', style: TextStyle(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: const Icon(Icons.article, color: Colors.grey, size: 48),
    );
  }
}
