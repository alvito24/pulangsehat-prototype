import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/article_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/health_article.dart';
import '../../models/user.dart';
import '../../widgets/article_card.dart';
import '../../widgets/create_task_dialog.dart';
import '../../services/activity_task_service.dart';
import 'article_reader_screen.dart';
import 'article_search_screen.dart';
import 'saved_articles_screen.dart';
import 'category_browser_screen.dart';

class HealthLibraryScreen extends StatefulWidget {
  const HealthLibraryScreen({Key? key}) : super(key: key);

  @override
  State<HealthLibraryScreen> createState() => _HealthLibraryScreenState();
}

class _HealthLibraryScreenState extends State<HealthLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  final ActivityTaskService _activityTaskService = ActivityTaskService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _scrollController.addListener(_onScroll);
    
    // Defer loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadInitialData() {
    debugPrint('[HealthLibraryScreen] 📚 _loadInitialData called');
    if (!mounted) return;
    
    final provider = context.read<ArticleProvider>();
    
    // Load all data via WebSocket (with HTTP fallback)
    provider.loadArticlesViaSocket(refresh: true);
    provider.loadRecommendations();
    provider.loadTrendingArticles();
    provider.loadSharedArticles();
    provider.loadReadingStreak();
    
    // Trigger article generation if content is low
    provider.triggerGeneration();
    debugPrint('[HealthLibraryScreen] 📚 All requests emitted');
  }

  void _onScroll() {
    // Check if widget is still mounted before accessing context
    if (!mounted) return;
    
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final provider = context.read<ArticleProvider>();
      if (!provider.isLoadingMore && provider.hasMore) {
        debugPrint('[HealthLibraryScreen] 📚 Loading more articles...');
        provider.loadArticlesViaSocket();
      }
    }
  }

  Future<void> _onRefresh() async {
    debugPrint('[HealthLibraryScreen] 🔄 Pull to refresh triggered');
    if (!mounted) return;
    
    final provider = context.read<ArticleProvider>();
    
    // Refresh via WebSocket (with HTTP fallback)
    await provider.refreshContentViaSocket();
    
    // Load other data in parallel
    await Future.wait([
      Future(() => provider.loadRecommendations()),
      Future(() => provider.loadTrendingArticles()),
      Future(() => provider.loadSharedArticles()),
      Future(() => provider.loadReadingStreak()),
    ]);
    
    debugPrint('[HealthLibraryScreen] ✅ Refresh completed');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Artikel Kesehatan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ArticleSearchScreen(),
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Beranda'),
            Tab(text: 'Jelajah'),
            Tab(text: 'Tersimpan'),
            Tab(text: 'Dibagikan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHomeTab(),
          _buildBrowseTab(),
          _buildSavedTab(),
          _buildSharedTab(),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: Consumer<ArticleProvider>(
        builder: (context, provider, child) {
          // Get current user role
          final authProvider = context.watch<AuthProvider>();
          final isPatient = authProvider.currentUser?.role == UserRole.patient;
          
          return ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              // AI Generation Indicator (Patient only, and not stale)
              if (isPatient && provider.isGenerating && !provider.isGeneratingStale) ...[
                _buildGeneratingBanner(provider.generatingCategory),
                const SizedBox(height: 16),
              ],
              
              // Loading indicator for initial load
              if (provider.isLoading && provider.articles.isEmpty) ...[
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Memuat artikel...'),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                // Reading Streak
                if (provider.readingStreak != null) ...[
                  _buildStreakCard(provider),
                  const SizedBox(height: 16),
                ],

                // Shared Articles Section
                if (provider.sharedArticles.isNotEmpty) ...[
                  _buildSectionHeader('Dibagikan untuk Anda', () {}),
                  const SizedBox(height: 12),
                  _buildSharedArticlesSection(provider),
                  const SizedBox(height: 24),
                ],

                // Recommendations Section (only if available)
                if (provider.recommendations.isNotEmpty) ...[
                  _buildSectionHeader('Rekomendasi untuk Anda', () {}),
                  const SizedBox(height: 12),
                  _buildRecommendationsSection(provider),
                  const SizedBox(height: 24),
                ],

                // Trending Section (only if available)
                if (provider.trendingArticles.isNotEmpty) ...[
                  _buildSectionHeader('Sedang Trending', () {}),
                  const SizedBox(height: 12),
                  _buildTrendingSection(provider),
                  const SizedBox(height: 24),
                ],

                // Latest Articles Section (main content)
                _buildSectionHeader('Artikel Terbaru', () {}),
                const SizedBox(height: 12),
                _buildLatestArticlesSection(provider),
              ],
            ],
          );
        },
      ),
    );
  }
  
  Widget _buildLatestArticlesSection(ArticleProvider provider) {
    if (provider.articles.isEmpty && !provider.isLoading) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.article_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Belum ada artikel',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              'Tarik ke bawah untuk memuat artikel baru',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        ...provider.articles.map((article) {
          final isSaved = provider.isArticleSaved(article.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ArticleCard(
              article: article,
              onTap: () => _navigateToArticle(article),
              onBookmark: () => _toggleBookmark(article),
              onCreateTask: () => _showCreateTaskDialog(article),
              isBookmarked: isSaved,
            ),
          );
        }),
        if (provider.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _buildGeneratingBanner(String? category) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.purple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade300.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✨ Membuat Artikel Baru',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category != null
                      ? 'AI sedang membuat konten untuk kategori $category...'
                      : 'AI sedang membuat konten kesehatan baru untuk Anda...',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 20),
            onPressed: () {
              // Manually dismiss the banner
              final provider = context.read<ArticleProvider>();
              provider.resetGeneratingState();
            },
            tooltip: 'Tutup',
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(ArticleProvider provider) {
    final streak = provider.readingStreak!;
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.local_fire_department, color: Colors.orange, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${streak.currentStreak} Hari Berturut-turut!',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${streak.totalArticlesRead} artikel dibaca',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            if (streak.isNewRecord)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Rekor!',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Text('Lihat Semua'),
        ),
      ],
    );
  }

  Widget _buildSharedArticlesSection(ArticleProvider provider) {
    final unreadShared = provider.sharedArticles
        .where((sa) => sa.isUnread)
        .take(3)
        .toList();

    if (unreadShared.isEmpty) return const SizedBox.shrink();

    return Column(
      children: unreadShared.map((shared) {
        final isSaved = provider.isArticleSaved(shared.article!.id);
        return ArticleCard(
          article: shared.article!,
          onTap: () => _navigateToArticle(shared.article!),
          onBookmark: () => _toggleBookmark(shared.article!),
          onCreateTask: () => _showCreateTaskDialog(shared.article!),
          isBookmarked: isSaved,
          showBadge: true,
          badgeText: 'Baru',
        );
      }).toList(),
    );
  }

  Widget _buildRecommendationsSection(ArticleProvider provider) {
    if (provider.recommendations.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Belum ada rekomendasi'),
        ),
      );
    }

    return Column(
      children: provider.recommendations.map((article) {
        final isSaved = provider.isArticleSaved(article.id);
        return ArticleCard(
          article: article,
          onTap: () => _navigateToArticle(article),
          onBookmark: () => _toggleBookmark(article),
          onCreateTask: () => _showCreateTaskDialog(article),
          isBookmarked: isSaved,
        );
      }).toList(),
    );
  }

  Widget _buildTrendingSection(ArticleProvider provider) {
    if (provider.trendingArticles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Belum ada artikel trending'),
        ),
      );
    }

    return Column(
      children: provider.trendingArticles.take(5).map((article) {
        final isSaved = provider.isArticleSaved(article.id);
        return ArticleCard(
          article: article,
          onTap: () => _navigateToArticle(article),
          onBookmark: () => _toggleBookmark(article),
          onCreateTask: () => _showCreateTaskDialog(article),
          isBookmarked: isSaved,
          showReadCount: true,
        );
      }).toList(),
    );
  }

  Widget _buildBrowseTab() {
    return const CategoryBrowserScreen();
  }

  Widget _buildSavedTab() {
    return const SavedArticlesScreen();
  }

  Widget _buildSharedTab() {
    return Consumer<ArticleProvider>(
      builder: (context, provider, child) {
        if (provider.sharedArticles.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.share, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Belum ada artikel yang dibagikan',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.sharedArticles.length,
          itemBuilder: (context, index) {
            final shared = provider.sharedArticles[index];
            final isSaved = provider.isArticleSaved(shared.article!.id);
            return ArticleCard(
              article: shared.article!,
              onTap: () => _navigateToArticle(shared.article!),
              onBookmark: () => _toggleBookmark(shared.article!),
              onCreateTask: () => _showCreateTaskDialog(shared.article!),
              isBookmarked: isSaved,
              subtitle: shared.caregiverNote != null
                  ? 'Catatan: ${shared.caregiverNote}'
                  : null,
              showBadge: shared.isUnread,
              badgeText: 'Belum dibaca',
            );
          },
        );
      },
    );
  }

  void _navigateToArticle(HealthArticle article) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleReaderScreen(article: article),
      ),
    );
  }

  Future<void> _toggleBookmark(HealthArticle article) async {
    final provider = context.read<ArticleProvider>();
    final isCurrentlySaved = provider.isArticleSaved(article.id);
    
    try {
      if (isCurrentlySaved) {
        await provider.unsaveArticle(article.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Artikel dihapus dari tersimpan')),
          );
        }
      } else {
        await provider.saveArticle(article.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Artikel disimpan')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showCreateTaskDialog(HealthArticle article) {
    showDialog(
      context: context,
      builder: (_) => CreateTaskDialog(
        article: article,
        onCreate: (title, type, frequency, target, unit) async {
          try {
            await _activityTaskService.createTask({
              'title': title,
              'activityType': type,
              'frequency': frequency,
              'articleId': article.id,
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
}
