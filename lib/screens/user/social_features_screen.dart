import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SocialPost {
  final String id;
  final String userId;
  final String userName;
  final String? userProfileImage;
  final String content;
  final String type; // 'achievement', 'habit', 'event', 'challenge'
  final DateTime timestamp;
  final int likes;
  final List<String> likedBy;
  final List<Comment> comments;

  SocialPost({
    required this.id,
    required this.userId,
    required this.userName,
    this.userProfileImage,
    required this.content,
    required this.type,
    required this.timestamp,
    this.likes = 0,
    this.likedBy = const [],
    this.comments = const [],
  });
}

class Comment {
  final String id;
  final String userId;
  final String userName;
  final String content;
  final DateTime timestamp;

  Comment({
    required this.id,
    required this.userId,
    required this.userName,
    required this.content,
    required this.timestamp,
  });
}

class SocialFeaturesScreen extends StatefulWidget {
  final bool comingSoon;
  const SocialFeaturesScreen({Key? key, this.comingSoon = false}) : super(key: key);

  @override
  State<SocialFeaturesScreen> createState() => _SocialFeaturesScreenState();
}

class _SocialFeaturesScreenState extends State<SocialFeaturesScreen> {
  int _selectedIndex = 0;
  bool _isLoading = false;
  final TextEditingController _postController = TextEditingController();

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }

  Future<void> _likePost(SocialPost post) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id;
    if (currentUserId == null) return;
    final postRef = FirebaseFirestore.instance.collection('posts').doc(post.id);
    final isLiked = post.likedBy.contains(currentUserId);
    await postRef.update({
      'likes': FieldValue.increment(isLiked ? -1 : 1),
      'likedBy': isLiked ? FieldValue.arrayRemove([currentUserId]) : FieldValue.arrayUnion([currentUserId]),
    });
  }

  void _addComment(SocialPost post) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;
    
    if (currentUser == null || _postController.text.trim().isEmpty) return;

    setState(() {
      // Remove all references to _socialPosts, as posts are now loaded from Firestore.
    });
    
    _postController.clear();
  }

  Future<void> _shareAchievement() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;
    if (currentUser == null || _postController.text.trim().isEmpty) return;
    final newPost = {
      'userId': currentUser.id,
      'userName': currentUser.name,
      'userProfileImage': currentUser.profileImageUrl,
      'content': _postController.text.trim(),
      'type': 'achievement',
      'timestamp': DateTime.now(),
      'likes': 0,
      'likedBy': [],
    };
    await FirebaseFirestore.instance.collection('posts').add(newPost);
    _postController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Achievement shared successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.comingSoon ? 'Coming Soon' : 'Community'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildTabBar(),
          if (_selectedIndex == 0) _buildFeedTab(),
          if (_selectedIndex == 1) _buildFriendsTab(),
          if (_selectedIndex == 2) _buildShareTab(),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton('Feed', 0, Icons.home),
          ),
          Expanded(
            child: _buildTabButton('Friends', 1, Icons.people),
          ),
          Expanded(
            child: _buildTabButton('Share', 2, Icons.share),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, int index, IconData icon) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedTab() {
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('posts').orderBy('timestamp', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \\${snapshot.error}', style: TextStyle(color: Colors.red)));
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No posts yet. Be the first to share!',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }
          final posts = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return SocialPost(
              id: doc.id,
              userId: data['userId'] ?? '',
              userName: data['userName'] ?? '',
              userProfileImage: data['userProfileImage'],
              content: data['content'] ?? '',
              type: data['type'] ?? 'achievement',
              timestamp: (data['timestamp'] as Timestamp).toDate(),
              likes: data['likes'] ?? 0,
              likedBy: List<String>.from(data['likedBy'] ?? []),
              comments: [], // Comments will be loaded separately
            );
          }).toList();
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              return _buildSocialPost(posts[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildFriendsTab() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Connect with Friends',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Find and connect with friends to share your environmental journey',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Friend connection feature coming soon!'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.person_add),
              label: const Text('Find Friends'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShareTab() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Share Your Achievement',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _postController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Share your environmental achievement or milestone...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _shareAchievement,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Share Achievement'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Quick Share Options',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickShareChip('Completed a habit streak! 🎉'),
                _buildQuickShareChip('Joined an environmental event 🌱'),
                _buildQuickShareChip('Earned a new badge! ⭐'),
                _buildQuickShareChip('Reduced my carbon footprint 📉'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickShareChip(String text) {
    return ActionChip(
      label: Text(text),
      onPressed: () {
        _postController.text = text;
      },
      backgroundColor: Colors.green.withOpacity(0.1),
    );
  }

  Widget _buildSocialPost(SocialPost post) {
    final authService = Provider.of<AuthService>(context);
    final currentUserId = authService.currentUser?.id;
    final isLiked = currentUserId != null && post.likedBy.contains(currentUserId);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: post.userProfileImage != null
                      ? NetworkImage(post.userProfileImage!)
                      : null,
                  child: post.userProfileImage == null
                      ? Text(post.userName[0])
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatTimestamp(post.timestamp),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildTypeIcon(post.type),
              ],
            ),
            const SizedBox(height: 12),
            Text(post.content),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: () => _likePost(post),
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : Colors.grey,
                  ),
                ),
                Text('${post.likes}'),
                const SizedBox(width: 16),
                IconButton(
                  onPressed: () => _showComments(post),
                  icon: const Icon(Icons.comment_outlined),
                ),
                Text('${post.comments.length}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'achievement':
        icon = Icons.emoji_events;
        color = Colors.amber;
        break;
      case 'habit':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'event':
        icon = Icons.event;
        color = Colors.blue;
        break;
      case 'challenge':
        icon = Icons.fitness_center;
        color = Colors.purple;
        break;
      default:
        icon = Icons.post_add;
        color = Colors.grey;
    }

    return Icon(icon, color: color, size: 20);
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _showComments(SocialPost post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildCommentsSheet(post),
    );
  }

  Widget _buildCommentsSheet(SocialPost post) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUser = authService.currentUser;
    final TextEditingController _commentController = TextEditingController();
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Comments',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .doc(post.id)
                  .collection('comments')
                  .orderBy('timestamp', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: \\${snapshot.error}', style: TextStyle(color: Colors.red)));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No comments yet. Be the first to comment!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text((data['userName'] ?? '?')[0]),
                      ),
                      title: Text(data['userName'] ?? ''),
                      subtitle: Text(data['content'] ?? ''),
                      trailing: Text(
                        _formatTimestamp((data['timestamp'] as Timestamp).toDate()),
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const Divider(),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: const InputDecoration(
                    hintText: 'Add a comment...',
                    border: InputBorder.none,
                  ),
                  onSubmitted: (text) async {
                    if (text.trim().isNotEmpty && currentUser != null) {
                      await FirebaseFirestore.instance
                          .collection('posts')
                          .doc(post.id)
                          .collection('comments')
                          .add({
                        'userId': currentUser.id,
                        'userName': currentUser.name,
                        'content': text.trim(),
                        'timestamp': DateTime.now(),
                      });
                      _commentController.clear();
                    }
                  },
                ),
              ),
              IconButton(
                onPressed: () async {
                  if (_commentController.text.trim().isNotEmpty && currentUser != null) {
                    await FirebaseFirestore.instance
                        .collection('posts')
                        .doc(post.id)
                        .collection('comments')
                        .add({
                      'userId': currentUser.id,
                      'userName': currentUser.name,
                      'content': _commentController.text.trim(),
                      'timestamp': DateTime.now(),
                    });
                    _commentController.clear();
                  }
                },
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }
} 