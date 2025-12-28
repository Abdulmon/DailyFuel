import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/educational_content_service.dart';
import 'package:dailyfuel_fyp/utils/category_utils.dart';
import 'package:intl/intl.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'educational_content_detail_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EducationalContentScreen extends StatefulWidget {
  const EducationalContentScreen({Key? key}) : super(key: key);

  @override
  State<EducationalContentScreen> createState() => _EducationalContentScreenState();
}

class _EducationalContentScreenState extends State<EducationalContentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedTag = 'All';
  bool _showLikedOnly = false;
  Set<String> _likedArticleIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadContent();
    final contentService = Provider.of<EducationalContentService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    contentService.loadUserReadArticles(authService.currentUser!.id);
    _loadLikedArticles();
  }

  Future<void> _loadLikedArticles() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(authService.currentUser!.id)
        .collection('liked_articles')
        .get();
    setState(() {
      _likedArticleIds = snapshot.docs.map((doc) => doc.id).toSet();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadContent() async {
    final contentService = Provider.of<EducationalContentService>(context, listen: false);
    await contentService.loadContent();
    
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
    await _loadLikedArticles();
  }

  @override
  Widget build(BuildContext context) {
    final contentService = Provider.of<EducationalContentService>(context);
    final authService = Provider.of<AuthService>(context);
    final String? errorMsg = contentService.error;
    final articlesRead = contentService.articlesRead;
    final totalArticles = contentService.content.length;
    final readCount = articlesRead.length;
    final recommended = contentService.content.where((c) => !articlesRead.contains(c.id)).toList();
    final recommendedArticle = recommended.isNotEmpty ? recommended.first : null;
    final allArticles = contentService.content;
    final displayedArticles = _showLikedOnly
        ? allArticles.where((a) => _likedArticleIds.contains(a.id)).toList()
        : allArticles;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMsg != null && errorMsg.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          errorMsg,
                          style: const TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadContent,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Custom TabBar without AppBar
                    Container(
                      color: Theme.of(context).colorScheme.surface,
                      child: TabBar(
                        controller: _tabController,
                        tabs: const [
                          Tab(text: 'Featured'),
                          Tab(text: 'All Content'),
                        ],
                      ),
                    ),
                    // Progress bar and stats
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (recommendedArticle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.recommend, color: Colors.green, size: 18),
                                  const SizedBox(width: 6),
                                  const Text('Recommended: '),
                                  Expanded(child: Text(recommendedArticle.title, style: const TextStyle(fontWeight: FontWeight.bold))),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    _buildSearchAndFilters(),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildFeaturedContent(),
                          _buildAllContent(),
                        ],
                      ),
                    ),
                  ],
                ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 80), // Place above the rate button
            child: FloatingActionButton(
              heroTag: 'liked-articles',
              onPressed: () {
                setState(() {
                  _showLikedOnly = !_showLikedOnly;
                });
              },
              child: Icon(_showLikedOnly ? Icons.favorite : Icons.favorite_border, color: Colors.pinkAccent),
              backgroundColor: Colors.white,
              foregroundColor: Colors.pinkAccent,
              tooltip: _showLikedOnly ? 'Show All' : 'Show Liked',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Search bar
          TextField(
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: 'Search educational content...',
              hintStyle: Theme.of(context).textTheme.bodyMedium,
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).inputDecorationTheme.fillColor,
            ),
          ),
          const SizedBox(height: 16),
          
          // Category and tag filters
          Column(
            children: [
              _buildFilterDropdown(
                'Category',
                _selectedCategory,
                ['All', ...CategoryUtils.getContentCategories()],
                (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              _buildFilterDropdown(
                'Tag',
                _selectedTag,
                ['All', 'Beginner', 'Intermediate', 'Advanced', 'Actionable', 'Sustainability', 'Environment', 'Science'],
                (value) {
                  setState(() {
                    _selectedTag = value;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> options, Function(String) onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      items: options.map((option) {
        return DropdownMenuItem(
          value: option,
          child: Text(option),
        );
      }).toList(),
      onChanged: (newValue) {
        if (newValue != null) {
          onChanged(newValue);
        }
      },
    );
  }

  Widget _buildFeaturedContent() {
    return Consumer<EducationalContentService>(
      builder: (context, contentService, child) {
        var featuredContent = contentService.content.where((c) => c.isFeatured).toList();
        if (_showLikedOnly) {
          featuredContent = featuredContent.where((a) => _likedArticleIds.contains(a.id)).toList();
        }
        if (featuredContent.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.featured_play_list_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No featured content yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Check back later for featured articles!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: _loadContent,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: featuredContent.length,
            itemBuilder: (context, index) {
              return _buildContentCard(featuredContent[index], true);
            },
          ),
        );
      },
    );
  }

  Widget _buildAllContent() {
    return Consumer<EducationalContentService>(
      builder: (context, contentService, child) {
        var filteredContent = contentService.content;
        // Apply search filter
        if (_searchQuery.isNotEmpty) {
          filteredContent = filteredContent.where((content) {
            return content.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                   content.content.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                   content.createdBy.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();
        }
        // Apply category filter
        if (_selectedCategory != 'All') {
          filteredContent = filteredContent.where((content) {
            return content.category == _selectedCategory;
          }).toList();
        }
        // Apply tag filter
        if (_selectedTag != 'All') {
          filteredContent = filteredContent.where((content) {
            return content.tags.contains(_selectedTag);
          }).toList();
        }
        // Apply liked filter
        if (_showLikedOnly) {
          filteredContent = filteredContent.where((a) => _likedArticleIds.contains(a.id)).toList();
        }
        if (filteredContent.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.article_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No content found',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Try adjusting your search or filters',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: _loadContent,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredContent.length,
            itemBuilder: (context, index) {
              return _buildContentCard(filteredContent[index], false);
            },
          ),
        );
      },
    );
  }

  Widget _buildContentCard(EducationalContent content, bool isFeatured) {
    final contentService = Provider.of<EducationalContentService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final articlesRead = contentService.articlesRead;
    final isRead = articlesRead.contains(content.id);
    final isLiked = _likedArticleIds.contains(content.id);
    return GestureDetector(
      onTap: () async {
        await contentService.markAsRead(content.id, authService.currentUser!.id);
        if (mounted) setState(() {});
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EducationalContentDetailScreen(content: content),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        elevation: isFeatured ? 6 : 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (content.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: Image.network(
                  content.imageUrl,
                  height: 140,
                    width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    color: Colors.grey[200],
                    child: const Center(child: Icon(Icons.broken_image, size: 48)),
                      ),
                    ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      content.title,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                                     Text(
                       content.description,
                       style: TextStyle(
                         fontSize: 14,
                         color: Colors.grey.shade600,
                       ),
                       maxLines: 3,
                       overflow: TextOverflow.ellipsis,
                     ),
                    const SizedBox(height: 16),
                    // Meta information
                    Row(
                      children: [
                        FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          future: FirebaseFirestore.instance.collection('users').doc(content.createdBy).get(),
                          builder: (context, snapshot) {
                            String? imageUrl;
                            String? name = content.createdByName;
                            if (snapshot.hasData && snapshot.data!.exists) {
                              final data = snapshot.data!.data();
                              imageUrl = data?['profileImageUrl'];
                              name = data?['name'] ?? name;
                            }
                            if (imageUrl != null && imageUrl.isNotEmpty) {
                              return CircleAvatar(
                                radius: 16,
                                backgroundColor: _getCategoryColor(content.category).withOpacity(0.1),
                                backgroundImage: NetworkImage(imageUrl),
                              );
                            } else {
                              return CircleAvatar(
                                radius: 16,
                                backgroundColor: _getCategoryColor(content.category).withOpacity(0.1),
                                child: Text(
                                  (name != null && name.isNotEmpty ? name[0] : '?').toUpperCase(),
                                  style: TextStyle(
                                    color: _getCategoryColor(content.category),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        Text(
                          content.createdByName.isNotEmpty ? content.createdByName : 'Unknown Organization',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('MMM dd, yyyy').format(content.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Icon(Icons.visibility, size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              '${content.totalRatings}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Icon(Icons.star, size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              '${content.averageRating.toStringAsFixed(1)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            IconButton(
                              icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: Colors.pinkAccent),
                              tooltip: isLiked ? 'Unlike' : 'Like',
                              onPressed: () => _toggleLike(content),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Tags
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: content.tags.take(3).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _readContent(content),
                            icon: const Icon(Icons.article),
                            label: const Text('Read Article'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _getCategoryColor(content.category),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                                             IconButton(
                           onPressed: () => _shareContent(content),
                           icon: const Icon(
                             Icons.share,
                             color: Colors.grey,
                           ),
                           tooltip: 'Share',
                         ),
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

  void _readContent(EducationalContent content) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EducationalContentDetailScreen(content: content),
      ),
    );
  }

  Future<void> _toggleLike(EducationalContent content) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser!.id;
    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('liked_articles')
        .doc(content.id);
    if (_likedArticleIds.contains(content.id)) {
      await docRef.delete();
      setState(() {
        _likedArticleIds.remove(content.id);
      });
    } else {
      await docRef.set({'likedAt': FieldValue.serverTimestamp()});
      setState(() {
        _likedArticleIds.add(content.id);
      });
    }
  }

  void _shareContent(EducationalContent content) {
    // TODO: Implement share functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share functionality coming soon!')),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'climate change':
        return Colors.red;
      case 'waste reduction':
        return Colors.green;
      case 'energy conservation':
        return Colors.blue;
      case 'biodiversity':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'climate change':
        return Icons.thermostat;
      case 'waste reduction':
        return Icons.recycling;
      case 'energy conservation':
        return Icons.lightbulb;
      case 'biodiversity':
        return Icons.park;
      default:
        return Icons.eco;
    }
  }
} 