import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/article_provider.dart';
import '../../widgets/article_card.dart';
import 'article_reader_screen.dart';

class ArticleListScreen extends StatefulWidget {
  final String? category;
  final String title;

  const ArticleListScreen({
    Key? key,
    this.category,
    required this.title,
  }) : super(key: key);

  @override
  State<ArticleListScreen> createState() => _ArticleListScreenState();
}

class _ArticleListScreenState extends State<ArticleListScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _selectedDifficulty;
  String _sortBy = 'relevance';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    
    // Defer loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadArticles();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadArticles() {
    final provider = context.read<ArticleProvider>();
    provider.loadArticles(
      category: widget.category,
      difficulty: _selectedDifficulty,
      sortBy: _sortBy,
      refresh: true,
    );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final provider = context.read<ArticleProvider>();
      if (!provider.isLoadingMore && provider.hasMore) {
        provider.loadArticles(
          category: widget.category,
          difficulty: _selectedDifficulty,
          sortBy: _sortBy,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() {
                _sortBy = value;
              });
              _loadArticles();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'relevance',
                child: Text('Relevansi'),
              ),
              const PopupMenuItem(
                value: 'date',
                child: Text('Terbaru'),
              ),
              const PopupMenuItem(
                value: 'popular',
                child: Text('Populer'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua'),
                  selected: _selectedDifficulty == null,
                  onSelected: (selected) {
                    setState(() {
                      _selectedDifficulty = null;
                    });
                    _loadArticles();
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Pemula'),
                  selected: _selectedDifficulty == 'BEGINNER',
                  onSelected: (selected) {
                    setState(() {
                      _selectedDifficulty = selected ? 'BEGINNER' : null;
                    });
                    _loadArticles();
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Menengah'),
                  selected: _selectedDifficulty == 'INTERMEDIATE',
                  onSelected: (selected) {
                    setState(() {
                      _selectedDifficulty = selected ? 'INTERMEDIATE' : null;
                    });
                    _loadArticles();
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Lanjutan'),
                  selected: _selectedDifficulty == 'ADVANCED',
                  onSelected: (selected) {
                    setState(() {
                      _selectedDifficulty = selected ? 'ADVANCED' : null;
                    });
                    _loadArticles();
                  },
                ),
              ],
            ),
          ),

          // Article List
          Expanded(
            child: Consumer<ArticleProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.articles.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.error != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${provider.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadArticles,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }

                if (provider.articles.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.article_outlined, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('Tidak ada artikel'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: provider.articles.length +
                      (provider.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == provider.articles.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final article = provider.articles[index];
                    return ArticleCard(
                      article: article,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ArticleReaderScreen(article: article),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
