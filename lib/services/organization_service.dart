import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/organization_model.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';


class OrganizationService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<OrganizationModel> _organizations = [];
  List<OrganizationContentModel> _organizationContent = [];
  List<OrganizationAnalyticsModel> _analytics = [];
  bool _isLoading = false;
  String? _error;

  List<OrganizationModel> get organizations => _organizations;
  List<OrganizationContentModel> get organizationContent => _organizationContent;
  List<OrganizationAnalyticsModel> get analytics => _analytics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load all organizations
  Future<void> loadOrganizations() async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('organizations')
          .where('isActive', isEqualTo: true)
          .orderBy('name')
          .get();

      _organizations = snapshot.docs
          .map((doc) => OrganizationModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();

      _setError(null);
    } catch (e) {
      _setError("Failed to load organizations: $e");
      _organizations = [];
    } finally {
      _setLoading(false);
    }
  }

  // Load organization by ID
  Future<OrganizationModel?> loadOrganization(String organizationId) async {
    _setLoading(true);
    try {
      final doc = await _firestore.collection('organizations').doc(organizationId).get();
      
      if (doc.exists) {
        return OrganizationModel.fromMap(doc.data()!).copyWith(id: doc.id);
      }
      return null;
    } catch (e) {
      _setError("Failed to load organization: $e");
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Create new organization
  Future<void> createOrganization(OrganizationModel organization) async {
    _setLoading(true);
    try {
      final docRef = await _firestore.collection('organizations').add(organization.toMap());
      final newOrganization = organization.copyWith(id: docRef.id);
      
      _organizations.add(newOrganization);
      _setError(null);
    } catch (e) {
      _setError("Failed to create organization: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // Update organization
  Future<void> updateOrganization(OrganizationModel organization) async {
    _setLoading(true);
    try {
      await _firestore.collection('organizations').doc(organization.id).update(organization.toMap());
      
      final index = _organizations.indexWhere((org) => org.id == organization.id);
      if (index != -1) {
        _organizations[index] = organization;
      }
      
      _setError(null);
    } catch (e) {
      _setError("Failed to update organization: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // Delete organization
  Future<void> deleteOrganization(String organizationId) async {
    _setLoading(true);
    try {
      await _firestore.collection('organizations').doc(organizationId).delete();
      _organizations.removeWhere((org) => org.id == organizationId);
      
      _setError(null);
    } catch (e) {
      _setError("Failed to delete organization: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // ORGANIZATION CONTENT MANAGEMENT
  Future<void> loadOrganizationContent({String? organizationId}) async {
    _setLoading(true);
    try {
      Query query = _firestore
          .collection('organization_content')
          .where('isApproved', isEqualTo: true)
          .orderBy('publishedAt', descending: true);

      if (organizationId != null) {
        query = query.where('organizationId', isEqualTo: organizationId);
      }

      final snapshot = await query.get();
      
      _organizationContent = snapshot.docs
          .map((doc) => OrganizationContentModel.fromMap(doc.data() as Map<String, dynamic>).copyWith(id: doc.id))
          .toList();

      _setError(null);
    } catch (e) {
      _setError("Failed to load organization content: $e");
      _organizationContent = [];
    } finally {
      _setLoading(false);
    }
  }

  // Create organization content
  Future<void> createOrganizationContent(OrganizationContentModel content) async {
    _setLoading(true);
    try {
      final docRef = await _firestore.collection('organization_content').add(content.toMap());
      final newContent = content.copyWith(id: docRef.id);
      
      _organizationContent.add(newContent);
      
      // Update organization content count
      await _firestore.collection('organizations').doc(content.organizationId).update({
        'contentCount': FieldValue.increment(1),
      });
      
      _setError(null);
    } catch (e) {
      _setError("Failed to create organization content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // Update organization content
  Future<void> updateOrganizationContent(OrganizationContentModel content) async {
    _setLoading(true);
    try {
      await _firestore.collection('organization_content').doc(content.id).update(content.toMap());
      
      final index = _organizationContent.indexWhere((c) => c.id == content.id);
      if (index != -1) {
        _organizationContent[index] = content;
      }
      
      _setError(null);
    } catch (e) {
      _setError("Failed to update organization content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // Delete organization content
  Future<void> deleteOrganizationContent(String contentId, String organizationId) async {
    _setLoading(true);
    try {
      await _firestore.collection('organization_content').doc(contentId).delete();
      _organizationContent.removeWhere((c) => c.id == contentId);
      
      // Update organization content count
      await _firestore.collection('organizations').doc(organizationId).update({
        'contentCount': FieldValue.increment(-1),
      });
      
      _setError(null);
    } catch (e) {
      _setError("Failed to delete organization content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // Approve organization content (admin function)
  Future<void> approveOrganizationContent(String contentId) async {
    _setLoading(true);
    try {
      await _firestore.collection('organization_content').doc(contentId).update({
        'isApproved': true,
      });
      
      final index = _organizationContent.indexWhere((c) => c.id == contentId);
      if (index != -1) {
        final updatedContent = _organizationContent[index].copyWith(isApproved: true);
        _organizationContent[index] = updatedContent;
      }
      
      _setError(null);
    } catch (e) {
      _setError("Failed to approve organization content: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // ORGANIZATION ANALYTICS
  Future<void> loadOrganizationAnalytics(String organizationId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('organization_analytics')
          .where('organizationId', isEqualTo: organizationId)
          .orderBy('date', descending: true)
          .limit(30) // Last 30 days
          .get();

      _analytics = snapshot.docs
          .map((doc) => OrganizationAnalyticsModel.fromMap(doc.data()))
          .toList();

      _setError(null);
    } catch (e) {
      _setError("Failed to load organization analytics: $e");
      _analytics = [];
    } finally {
      _setLoading(false);
    }
  }

  // Generate analytics for organization
  Future<void> generateOrganizationAnalytics(String organizationId) async {
    _setLoading(true);
    try {
      // Get organization events
      final eventsSnapshot = await _firestore
          .collection('events')
          .where('organizerId', isEqualTo: organizationId)
          .get();

      final events = eventsSnapshot.docs
          .map((doc) => EventModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();

      // Get organization content
      final contentSnapshot = await _firestore
          .collection('organization_content')
          .where('organizationId', isEqualTo: organizationId)
          .where('isApproved', isEqualTo: true)
          .get();

      final content = contentSnapshot.docs
          .map((doc) => OrganizationContentModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();

      // Calculate analytics
      final totalEvents = events.length;
      final totalParticipants = events.fold(0, (sum, event) => sum + event.participants.length);
      final totalContentViews = content.fold(0, (sum, item) => sum + item.views);
      final totalContentLikes = content.fold(0, (sum, item) => sum + item.ratingCount);

      // Calculate average ratings
      final eventRatings = events.where((e) => e.comments.isNotEmpty).map((e) => 
        e.comments.fold(0.0, (sum, comment) => sum + 1) / e.comments.length
      ).toList();
      
      final averageEventRating = eventRatings.isNotEmpty 
        ? eventRatings.reduce((a, b) => a + b) / eventRatings.length 
        : 0.0;

      final contentRatings = content.where((c) => c.ratingCount > 0).map((c) => c.rating).toList();
      final averageContentRating = contentRatings.isNotEmpty 
        ? contentRatings.reduce((a, b) => a + b) / contentRatings.length 
        : 0.0;

      // Category breakdowns
      final eventCategoryBreakdown = <String, int>{};
      for (final event in events) {
        final category = event.category.toString().split('.').last;
        eventCategoryBreakdown[category] = (eventCategoryBreakdown[category] ?? 0) + 1;
      }

      final contentCategoryBreakdown = <String, int>{};
      for (final item in content) {
        contentCategoryBreakdown[item.category] = (contentCategoryBreakdown[item.category] ?? 0) + 1;
      }

      // Top performing events and content
      final topPerformingEvents = events
          .map((e) => {
            'id': e.id,
            'name': e.name,
            'participants': e.participants.length,
            'rating': e.comments.isNotEmpty ? e.comments.length.toDouble() : 0.0,
          })
          .toList()
        ..sort((a, b) => (b['participants'] as int).compareTo(a['participants'] as int));

      final topPerformingContent = content
          .map((c) => {
            'id': c.id,
            'title': c.title,
            'views': c.views,
            'rating': c.rating,
          })
          .toList()
        ..sort((a, b) => (b['views'] as int).compareTo(a['views'] as int));

      // Create analytics model
      final analytics = OrganizationAnalyticsModel(
        organizationId: organizationId,
        date: DateTime.now(),
        totalEvents: totalEvents,
        totalParticipants: totalParticipants,
        totalContentViews: totalContentViews,
        totalContentLikes: totalContentLikes,
        averageEventRating: averageEventRating,
        averageContentRating: averageContentRating,
        eventCategoryBreakdown: eventCategoryBreakdown,
        contentCategoryBreakdown: contentCategoryBreakdown,
        topPerformingEvents: topPerformingEvents.take(5).toList(),
        topPerformingContent: topPerformingContent.take(5).toList(),
      );

      // Save analytics
      await _firestore.collection('organization_analytics').add(analytics.toMap());
      
      _analytics.insert(0, analytics);
      _setError(null);
    } catch (e) {
      _setError("Failed to generate organization analytics: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  // LOCAL EVENT DISCOVERY
  List<EventModel> getLocalEvents(String city, {double radiusKm = 50}) {
    // This would typically use geolocation services
    // For now, we'll filter by city name
    return []; // Placeholder - would be implemented with actual location data
  }

  List<OrganizationModel> getOrganizationsByLocation(String city) {
    return _organizations.where((org) => 
      org.city?.toLowerCase() == city.toLowerCase()
    ).toList();
  }

  List<OrganizationModel> getOrganizationsByCategory(String category) {
    return _organizations.where((org) => 
      org.categories.contains(category)
    ).toList();
  }

  List<OrganizationModel> getVerifiedOrganizations() {
    return _organizations.where((org) => org.isVerified).toList();
  }

  List<OrganizationContentModel> getContentByCategory(String category) {
    return _organizationContent.where((content) => 
      content.category == category
    ).toList();
  }

  List<OrganizationContentModel> getContentByOrganization(String organizationId) {
    return _organizationContent.where((content) => 
      content.organizationId == organizationId
    ).toList();
  }

  List<OrganizationContentModel> getFeaturedContent() {
    return _organizationContent.where((content) => 
      content.isFeatured
    ).toList();
  }

  List<OrganizationContentModel> searchOrganizationContent(String query) {
    final lowercaseQuery = query.toLowerCase();
    
    return _organizationContent.where((content) =>
      content.title.toLowerCase().contains(lowercaseQuery) ||
      content.content.toLowerCase().contains(lowercaseQuery) ||
      content.organizationName.toLowerCase().contains(lowercaseQuery) ||
      content.tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery))
    ).toList();
  }

  // Rate organization
  Future<void> rateOrganization(String organizationId, double rating) async {
    try {
      final orgRef = _firestore.collection('organizations').doc(organizationId);
      
      await _firestore.runTransaction((transaction) async {
        final orgDoc = await transaction.get(orgRef);
        if (!orgDoc.exists) {
          throw Exception('Organization not found');
        }

        final org = OrganizationModel.fromMap(orgDoc.data()!);
        final currentRating = org.rating;
        final currentCount = org.ratingCount;
        
        // Calculate new average rating
        final newCount = currentCount + 1;
        final newRating = ((currentRating * currentCount) + rating) / newCount;
        
        final updatedOrg = org.copyWith(
          rating: newRating,
          ratingCount: newCount,
        );
        
        transaction.update(orgRef, updatedOrg.toMap());
      });

      // Refresh organizations
      await loadOrganizations();

    } catch (e) {
      print('Error rating organization: $e');
    }
  }

  // Get organization statistics
  Map<String, dynamic> getOrganizationStats(String organizationId) {
    final org = _organizations.firstWhere((o) => o.id == organizationId);
    final orgContent = _organizationContent.where((c) => c.organizationId == organizationId).toList();
    
    return {
      'totalEvents': org.eventCount,
      'totalContent': org.contentCount,
      'totalMembers': org.memberCount,
      'averageRating': org.rating,
      'ratingCount': org.ratingCount,
      'totalContentViews': orgContent.fold(0, (sum, content) => sum + content.views),
      'isVerified': org.isVerified,
      'foundedDate': org.foundedDate,
    };
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!loading) {
      notifyListeners();
    }
  }

  void _setError(String? errorMessage) {
    _error = errorMessage;
    notifyListeners(); // UI should check if (mounted) after async calls
  }
} 