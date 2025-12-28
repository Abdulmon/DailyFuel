import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EducationalContent {
  final String id;
  final String title;
  final String description;
  final String category;
  final String difficulty;
  final String content;
  final String imageUrl;
  final DateTime createdAt;
  final String createdBy;
  final String createdByName;
  final double averageRating;
  final int totalRatings;
  final List<String> tags;
  final bool isPublished;
  final bool isFeatured;

  EducationalContent({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.content,
    this.imageUrl = '',
    required this.createdAt,
    required this.createdBy,
    required this.createdByName,
    this.averageRating = 0.0,
    this.totalRatings = 0,
    this.tags = const [],
    this.isPublished = true,
    this.isFeatured = false,
  });

  factory EducationalContent.fromMap(Map<String, dynamic> map) {
    return EducationalContent(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      difficulty: map['difficulty'] ?? 'beginner',
      content: map['content'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
      createdBy: map['createdBy'] ?? '',
      createdByName: map['createdByName'] ?? '',
      averageRating: (map['averageRating'] ?? 0.0).toDouble(),
      totalRatings: map['totalRatings'] ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
      isPublished: map['isPublished'] ?? true,
      isFeatured: map['isFeatured'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'difficulty': difficulty,
      'content': content,
      'imageUrl': imageUrl,
      'createdAt': createdAt,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'averageRating': averageRating,
      'totalRatings': totalRatings,
      'tags': tags,
      'isPublished': isPublished,
      'isFeatured': isFeatured,
    };
  }

  EducationalContent copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? difficulty,
    String? content,
    String? imageUrl,
    DateTime? createdAt,
    String? createdBy,
    String? createdByName,
    double? averageRating,
    int? totalRatings,
    List<String>? tags,
    bool? isPublished,
    bool? isFeatured,
  }) {
    return EducationalContent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      tags: tags ?? this.tags,
      isPublished: isPublished ?? this.isPublished,
      isFeatured: isFeatured ?? this.isFeatured,
    );
  }
}

class ContentRating {
  final String id;
  final String contentId;
  final String userId;
  final double rating;
  final String review;
  final DateTime createdAt;

  ContentRating({
    required this.id,
    required this.contentId,
    required this.userId,
    required this.rating,
    this.review = '',
    required this.createdAt,
  });

  factory ContentRating.fromMap(Map<String, dynamic> map) {
    return ContentRating(
      id: map['id'] ?? '',
      contentId: map['contentId'] ?? '',
      userId: map['userId'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
      review: map['review'] ?? '',
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contentId': contentId,
      'userId': userId,
      'rating': rating,
      'review': review,
      'createdAt': createdAt,
    };
  }
}

class EducationalContentService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<EducationalContent> _content = [];
  List<ContentRating> _ratings = [];
  bool _isLoading = false;
  String? _error;
  Set<String> _articlesRead = {};

  List<EducationalContent> get content => _content;
  List<ContentRating> get ratings => _ratings;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Set<String> get articlesRead => _articlesRead;

  Future<void> loadContent() async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('educational_content')
          .where('isPublished', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _content = snapshot.docs
            .map((doc) => EducationalContent.fromMap(doc.data()).copyWith(id: doc.id))
            .toList();
      } else {
        _content = [];
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to load educational content: $e");
      _content = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addContent(EducationalContent content) async {
    _setLoading(true);
    try {
      final docRef = await _firestore.collection('educational_content').add(content.toMap());
      final newContent = content.copyWith(id: docRef.id);
      _content.add(newContent);
      _setError(null);
    } catch (e) {
      _setError("Failed to add content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> updateContent(EducationalContent content) async {
    _setLoading(true);
    try {
      await _firestore.collection('educational_content').doc(content.id).update(content.toMap());
      final index = _content.indexWhere((c) => c.id == content.id);
      if (index != -1) {
        _content[index] = content;
      }
      _setError(null);
    } catch (e) {
      _setError("Failed to update content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> deleteContent(String contentId) async {
    _setLoading(true);
    try {
      await _firestore.collection('educational_content').doc(contentId).delete();
      _content.removeWhere((content) => content.id == contentId);
      _setError(null);
    } catch (e) {
      _setError("Failed to delete content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> rateContent(String contentId, String userId, double rating, String review) async {
    _setLoading(true);
    try {
      final contentRating = ContentRating(
        id: '',
        contentId: contentId,
        userId: userId,
        rating: rating,
        review: review,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('content_ratings').add(contentRating.toMap());
      
      // Update content average rating
      await _updateContentRating(contentId);
      
      _setError(null);
    } catch (e) {
      _setError("Failed to rate content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> _updateContentRating(String contentId) async {
    try {
      final ratingsSnapshot = await _firestore
          .collection('content_ratings')
          .where('contentId', isEqualTo: contentId)
          .get();

      if (ratingsSnapshot.docs.isNotEmpty) {
        final ratings = ratingsSnapshot.docs
            .map((doc) => ContentRating.fromMap(doc.data()))
            .toList();

        final totalRating = ratings.fold(0.0, (sum, rating) => sum + rating.rating);
        final averageRating = totalRating / ratings.length;

        await _firestore.collection('educational_content').doc(contentId).update({
          'averageRating': averageRating,
          'totalRatings': ratings.length,
        });
      }
    } catch (e) {
      print('Failed to update content rating: $e');
    }
  }

  Future<void> loadUserReadArticles(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists && userDoc.data()!.containsKey('articlesRead')) {
        _articlesRead = Set<String>.from(userDoc['articlesRead'] ?? []);
      } else {
        _articlesRead = {};
      }
      notifyListeners();
    } catch (e) {
      _articlesRead = {};
    }
  }

  Future<void> markAsRead(String articleId, String userId) async {
    if (_articlesRead.contains(articleId)) return;
    _articlesRead.add(articleId);
    notifyListeners();
    try {
      await _firestore.collection('users').doc(userId).update({
        'articlesRead': _articlesRead.toList(),
      });
    } catch (e) {
      // Optionally handle error
    }
  }

  List<EducationalContent> getContentByCategory(String category) {
    return _content.where((content) => content.category == category).toList();
  }

  List<EducationalContent> getContentByDifficulty(String difficulty) {
    return _content.where((content) => content.difficulty == difficulty).toList();
  }

  List<EducationalContent> searchContent(String query) {
    return _content.where((content) =>
        content.title.toLowerCase().contains(query.toLowerCase()) ||
        content.description.toLowerCase().contains(query.toLowerCase()) ||
        content.tags.any((tag) => tag.toLowerCase().contains(query.toLowerCase()))).toList();
  }

  Future<void> loadContentByCreator(String creatorId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('educational_content')
          .where('createdBy', isEqualTo: creatorId)
          .orderBy('createdAt', descending: true)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _content = snapshot.docs
            .map((doc) => EducationalContent.fromMap(doc.data()).copyWith(id: doc.id))
            .toList();
      } else {
        _content = [];
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to load educational content: $e");
      _content = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<List<EducationalContent>> fetchContentByCreator(String creatorId) async {
    print('Fetching content for org ID: $creatorId');
    try {
      final snapshot = await _firestore
          .collection('educational_content')
          .where('createdBy', isEqualTo: creatorId)
          .orderBy('createdAt', descending: true)
          .get();
      print('Firestore returned ${snapshot.docs.length} docs');
      for (var doc in snapshot.docs) {
        print('Doc ID: ${doc.id}, createdBy: ${doc['createdBy']}');
      }
      return snapshot.docs
          .map((doc) => EducationalContent.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();
    } catch (e) {
      print('Failed to fetch content by creator: $e');
      return [];
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    WidgetsBinding.instance.addPostFrameCallback((_) {
    notifyListeners();
  });
  }

  void _setError(String? error) {
    _error = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
    notifyListeners();
  }); 
  }
} 