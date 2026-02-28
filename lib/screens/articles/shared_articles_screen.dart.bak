import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/shared_article.dart';
import '../../providers/article_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/article_card.dart';
import '../../widgets/empty_state.dart';
import '../../utils/auth_utils.dart';
import 'article_reader_screen.dart';

class SharedArticlesScreen extends StatefulWidget {
  const SharedArticlesScreen({super.key});

  @override
  State<SharedArticlesScreen> createState() => _SharedArticlesScreenState();
}

class _SharedArticlesScreenState extends State<SharedArticlesScreen> {
  String? _selectedPatientId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSharedArticles();
  }

  Future<void> _loadSharedArticles() async {
    setState(() => _isLoading = true);
    
    final articleProvider = Provider.of<ArticleProvider>(context, listen: false);
    
    try {
      if (AuthUtils.isCaregiver(context)) {
        await articleProvider.loadSentArticles(patientId: _selectedPatientId);
      } else {
        await articleProvider.loadReceivedArticles();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat artikel: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCaregiver = AuthUtils.isCaregiver(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isCaregiver ? 'Artikel yang Saya Bagikan' : 'Artikel dari Caregiver'),
        actions: [
          if (isCaregiver)
            PopupMenuButton<String>(
              icon: const Icon(Icons.filter_list),
              onSelected: (patientId) {
                setState(() {
                  _selectedPatientId = patientId == 'all' ? null : patientId;
                });
                _loadSharedArticles();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'all',
                  child: Text('Semua Pasien'),
                ),
              ],
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSharedArticles,
              child: Consumer<ArticleProvider>(
                builder: (context, provider, child) {
                  final sharedArticles = isCaregiver
                      ? provider.sentArticles
                      : provider.receivedArticles;

                  if (sharedArticles.isEmpty) {
                    return EmptyState(
                      icon: Icons.share,
                      title: isCaregiver
                          ? 'Belum Ada Artikel yang Dibagikan'
                          : 'Belum Ada Artikel dari Caregiver',
                      message: isCaregiver
                          ? 'Bagikan artikel kesehatan kepada pasien Anda'
                          : 'Caregiver Anda belum membagikan artikel',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sharedArticles.length,
                    itemBuilder: (context, index) {
                      final sharedArticle = sharedArticles[index];
                      return _buildSharedArticleCard(
                        context,
                        sharedArticle,
                        isCaregiver,
                      );
                    },
                  );
                },
              ),
            ),
    );
  }

  Widget _buildSharedArticleCard(
    BuildContext context,
    SharedArticle sharedArticle,
    bool isCaregiver,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ArticleCard(
            article: sharedArticle.article,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArticleReaderScreen(
                    article: sharedArticle.article,
                  ),
                ),
              );
            },
          ),
          
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isCaregiver ? Icons.send : Icons.person,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isCaregiver
                          ? 'Dibagikan ke: ${sharedArticle.patientName}'
                          : 'Dari: ${sharedArticle.caregiverName}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatDate(sharedArticle.sharedAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
                
                if (sharedArticle.caregiverNotes != null &&
                    sharedArticle.caregiverNotes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[100]!),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.note, size: 16, color: Colors.blue[700]),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            sharedArticle.caregiverNotes!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                
                if (isCaregiver) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildMetric(
                        icon: Icons.visibility,
                        label: sharedArticle.viewedAt != null ? 'Dilihat' : 'Belum dilihat',
                        color: sharedArticle.viewedAt != null ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 16),
                      _buildMetric(
                        icon: Icons.check_circle,
                        label: sharedArticle.readAt != null ? 'Dibaca' : 'Belum dibaca',
                        color: sharedArticle.readAt != null ? Colors.blue : Colors.grey,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} menit lalu';
      }
      return '${difference.inHours} jam lalu';
    } else if (difference.inDays == 1) {
      return 'Kemarin';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
