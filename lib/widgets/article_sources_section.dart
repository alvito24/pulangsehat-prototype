import 'package:flutter/material.dart';
import '../models/health_article.dart';
import 'source_list_item.dart';

class ArticleSourcesSection extends StatelessWidget {
  final List<ArticleSource> sources;

  const ArticleSourcesSection({Key? key, required this.sources})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.library_books, color: Colors.blue.shade700),
            const SizedBox(width: 8),
            const Text(
              'Sumber Referensi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Artikel ini menggunakan ${sources.length} sumber terpercaya:',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 16),
        ...sources.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final source = entry.value;
          return SourceListItem(
            index: index,
            source: source,
          );
        }).toList(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Semua sumber telah diverifikasi dari organisasi kesehatan terpercaya',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
