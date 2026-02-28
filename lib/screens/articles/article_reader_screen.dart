import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../models/health_article.dart';
import '../../providers/article_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/article_sources_section.dart';
import '../../widgets/trust_indicator_badge.dart';
import '../../widgets/article_card.dart';
import '../../widgets/share_article_dialog.dart';
import '../../widgets/create_task_dialog.dart';
import '../../utils/auth_utils.dart';
import '../../services/activity_task_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ArticleReaderScreen extends StatefulWidget {
  final HealthArticle article;

  const ArticleReaderScreen({Key? key, required this.article})
      : super(key: key);

  @override
  State<ArticleReaderScreen> createState() => _ArticleReaderScreenState();
}

class _ArticleReaderScreenState extends State<ArticleReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  final ActivityTaskService _activityTaskService = ActivityTaskService();
  Timer? _readingTimer;
  int _readDurationSeconds = 0;
  double _scrollProgress = 0.0;
  bool _isSaved = false;
  List<HealthArticle> _relatedArticles = [];
  ArticleProvider? _articleProvider; // Store provider reference

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _startReadingTimer();
    _loadRelatedArticles();
    _checkIfSaved();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Save provider reference safely
    _articleProvider = context.read<ArticleProvider>();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _readingTimer?.cancel();
    _trackReading();
    super.dispose();
  }

  void _startReadingTimer() {
    _readingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _readDurationSeconds++;
      });
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      setState(() {
        _scrollProgress = (currentScroll / maxScroll * 100).clamp(0, 100);
      });
    }
  }

  Future<void> _loadRelatedArticles() async {
    try {
      final articleService = context.read<ArticleProvider>();
      final articles = await articleService.getArticleById(widget.article.id);
      // In real implementation, fetch related articles from API
      setState(() {
        _relatedArticles = [];
      });
    } catch (e) {
      debugPrint('Error loading related articles: $e');
    }
  }

  void _checkIfSaved() {
    final provider = _articleProvider ?? context.read<ArticleProvider>();
    setState(() {
      _isSaved = provider.isArticleSaved(widget.article.id);
    });
  }

  Future<void> _trackReading() async {
    // Use stored provider reference to avoid context access in dispose
    if (_articleProvider == null) return;
    
    final completed = _scrollProgress >= 80;
    
    try {
      await _articleProvider!.trackReading(
        widget.article.id,
        readDurationSeconds: _readDurationSeconds,
        scrollProgress: _scrollProgress.toInt(),
        completed: completed,
      );
    } catch (e) {
      debugPrint('Error tracking reading: $e');
    }
  }

  Future<void> _toggleSave() async {
    final provider = _articleProvider ?? context.read<ArticleProvider>();
    
    try {
      if (_isSaved) {
        await provider.unsaveArticle(widget.article.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Artikel dihapus dari tersimpan')),
          );
        }
      } else {
        await provider.saveArticle(widget.article.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Artikel disimpan')),
          );
        }
      }
      setState(() {
        _isSaved = !_isSaved;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showShareDialog() {
    // Check if user is caregiver using AuthUtils
    if (!AuthUtils.isCaregiver(context)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hanya caregiver yang dapat membagikan artikel')),
      );
      return;
    }

    // Show share dialog
    showDialog(
      context: context,
      builder: (context) => ShareArticleDialog(article: widget.article),
    );
  }

  void _showCreateTaskDialog() {
    showDialog(
      context: context,
      builder: (_) => CreateTaskDialog(
        article: widget.article,
        onCreate: (title, type, frequency, target, unit) async {
          try {
            await _activityTaskService.createTask({
              'title': title,
              'activityType': type,
              'frequency': frequency,
              'articleId': widget.article.id,
              'targetValue': target,
              'unit': unit,
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tugas berhasil dibuat')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Gagal membuat tugas: $e')),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Artikel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _showShareDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress Indicator
          LinearProgressIndicator(
            value: _scrollProgress / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              Theme.of(context).primaryColor,
            ),
          ),
          
          // Content
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                // Title
                Text(
                  widget.article.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Meta Information
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TrustIndicatorBadge(sourceCount: widget.article.sources.length),
                    if (widget.article.reviewStatus != null)
                      _buildReviewStatusBadge(),
                    _buildReadTimeBadge(),
                  ],
                ),
                const SizedBox(height: 8),

                // Last Reviewed Date
                if (widget.article.lastReviewedAt != null)
                  Text(
                    'Terakhir ditinjau: ${_formatDate(widget.article.lastReviewedAt!)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const SizedBox(height: 16),

                // Featured Image
                if (widget.article.featuredImage != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      widget.article.featuredImage!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 200,
                          color: Colors.grey[300],
                          child: const Icon(Icons.image, size: 64),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Content
                Text(
                  widget.article.content,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),

                // AI Transparency Disclaimer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Artikel ini dibuat dengan bantuan AI dan telah ditinjau untuk akurasi. Selalu konsultasikan dengan profesional kesehatan untuk saran medis.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Sources Section
                ArticleSourcesSection(sources: widget.article.sources),
                const SizedBox(height: 32),

                // Related Articles
                if (_relatedArticles.isNotEmpty) ...[
                  const Text(
                    'Artikel Terkait',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._relatedArticles.map((article) => ArticleCard(
                        article: article,
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ArticleReaderScreen(article: article),
                            ),
                          );
                        },
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Simpan Button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleSave,
                  icon: Icon(
                    _isSaved ? Icons.bookmark : Icons.bookmark_border,
                    size: 20,
                  ),
                  label: Text(_isSaved ? 'Tersimpan' : 'Simpan'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(
                      color: _isSaved ? Colors.green : Colors.grey,
                    ),
                    foregroundColor: _isSaved ? Colors.green : Colors.grey[700],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Buat Tugas Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showCreateTaskDialog,
                  icon: const Icon(Icons.add_task, size: 20),
                  label: const Text('Buat Tugas'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewStatusBadge() {
    Color color;
    String label;

    switch (widget.article.reviewStatus?.toUpperCase()) {
      case 'VERIFIED':
        color = Colors.green;
        label = 'Terverifikasi';
        break;
      case 'PENDING':
        color = Colors.orange;
        label = 'Menunggu Tinjauan';
        break;
      default:
        color = Colors.grey;
        label = widget.article.reviewStatus ?? '';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_user, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadTimeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.access_time, size: 14, color: Colors.grey[700]),
          const SizedBox(width: 4),
          Text(
            '${widget.article.readTimeMinutes} menit',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
