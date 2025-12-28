import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';
import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/user_model.dart';

class EventService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<EventModel> _events = [];
  bool _isLoading = false;
  String? _error;

  List<EventModel> get events => List.unmodifiable(_events);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadEvents() async {
    _setLoading(true);
    _setError(null);

    try {
      final snapshot = await _firestore
          .collection('events')
          .orderBy('date', descending: false)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _events = snapshot.docs.map((doc) {
          final data = doc.data();
          return EventModel.fromMap(data).copyWith(id: doc.id);
        }).toList();
      } else {
        _events = [];
      }
    } catch (e) {
      _setError("Failed to load events: $e");
      _events = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> createEvent(EventModel event) async {
    _setLoading(true);
    _setError(null);

    try {
      final docRef = await _firestore.collection('events').add(event.toMap());
      final newEvent = event.copyWith(id: docRef.id);
      _events.add(newEvent);
    } catch (e) {
      _setError("Failed to create event: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateEvent(EventModel event) async {
    _setLoading(true);
    _setError(null);

    try {
      await _firestore.collection('events').doc(event.id).update(event.toMap());
      final index = _events.indexWhere((e) => e.id == event.id);
      if (index != -1) {
        _events[index] = event;
      }
    } catch (e) {
      _setError("Failed to update event: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteEvent(String eventId) async {
    _setLoading(true);
    _setError(null);

    try {
      await _firestore.collection('events').doc(eventId).delete();
      _events.removeWhere((event) => event.id == eventId);
    } catch (e) {
      _setError("Failed to delete event: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> joinEvent(String eventId, UserModel user) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    if (event.participants.any((p) => p.uid == user.id)) return;
    if (event.isFull) {
      _setError("Event is already full");
      return;
    }

    _setLoading(true);
    _setError(null);

    try {
      final newParticipant = ParticipantEntry(
        uid: user.id,
        name: user.name,
        profileImageUrl: user.profileImageUrl,
      );
      final updatedParticipants = List<ParticipantEntry>.from(event.participants)..add(newParticipant);
      await _firestore.collection('events').doc(eventId).update({
        'participants': updatedParticipants.map((e) => e.toMap()).toList(),
      });
      _events[index] = event.copyWith(participants: updatedParticipants);

      // Update user's joinedEvents (do not award points)
      final userRef = _firestore.collection('users').doc(user.id);
      final userSnapshot = await userRef.get();
      if (userSnapshot.exists) {
        final userData = userSnapshot.data()!;
        final joinedEvents = List<String>.from(userData['joinedEvents'] ?? []);
        if (!joinedEvents.contains(eventId)) {
          joinedEvents.add(eventId);
        }
        await userRef.update({
          'joinedEvents': joinedEvents,
        });
      }
    } catch (e) {
      _setError("Failed to join event: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> leaveEvent(String eventId, String userId) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    if (!event.participants.any((p) => p.uid == userId)) return;

    _setLoading(true);
    _setError(null);

    try {
      final updatedParticipants = List<ParticipantEntry>.from(event.participants)
        ..removeWhere((p) => p.uid == userId);
      await _firestore.collection('events').doc(eventId).update({
        'participants': updatedParticipants.map((e) => e.toMap()).toList(),
      });
      _events[index] = event.copyWith(participants: updatedParticipants);

      // Update user's joinedEvents
      final userRef = _firestore.collection('users').doc(userId);
      final userSnapshot = await userRef.get();
      if (userSnapshot.exists) {
        final userData = userSnapshot.data()!;
        final joinedEvents = List<String>.from(userData['joinedEvents'] ?? []);
        joinedEvents.remove(eventId);
        await userRef.update({
          'joinedEvents': joinedEvents,
        });
      }
    } catch (e) {
      _setError("Failed to leave event: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addComment(String eventId, CommentModel comment) async {
    final index = _events.indexWhere((event) => event.id == eventId);
    if (index == -1) return;

    _setLoading(true);
    _setError(null);

    try {
      final event = _events[index];
      final updatedComments = List<CommentModel>.from(event.comments)..add(comment);

      await _firestore.collection('events').doc(eventId).update({
        'comments': updatedComments.map((c) => c.toMap()).toList(),
      });

      _events[index] = event.copyWith(comments: updatedComments);
    } catch (e) {
      _setError("Failed to add comment: $e");
    } finally {
      _setLoading(false);
    }
  }

  List<EventModel> getEventsForCategory(EventCategory category) {
    return _events.where((e) => e.category == category).toList();
  }

  List<EventModel> getUpcomingEvents() {
    final now = DateTime.now();
    return _events
        .where((e) => e.date.isAfter(now))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<EventModel> getEventsJoinedByUser(String userId) {
    return _events.where((e) => e.participants.any((p) => p.uid == userId)).toList();
  }

  List<EventModel> getEventsCreatedByOrganization(String organizerId) {
    return _events.where((e) => e.organizerId == organizerId).toList();
  }

  // Enhanced organization event management
  Map<String, dynamic> getOrganizationEventStats(String organizerId) {
    final orgEvents = _events.where((e) => e.organizerId == organizerId).toList();
    
    if (orgEvents.isEmpty) {
      return {
        'totalEvents': 0,
        'totalParticipants': 0,
        'upcomingEvents': 0,
        'pastEvents': 0,
        'averageParticipants': 0,
        'categoryBreakdown': {},
        'totalComments': 0,
      };
    }

    final totalEvents = orgEvents.length;
    final totalParticipants = orgEvents.fold(0, (sum, event) => sum + event.participants.length);
    final upcomingEvents = orgEvents.where((e) => !e.isPast).length;
    final pastEvents = orgEvents.where((e) => e.isPast).length;
    final averageParticipants = totalParticipants / totalEvents;
    final totalComments = orgEvents.fold(0, (sum, event) => sum + event.comments.length);

    final categoryBreakdown = <String, int>{};
    for (final event in orgEvents) {
      final category = event.category.toString().split('.').last;
      categoryBreakdown[category] = (categoryBreakdown[category] ?? 0) + 1;
    }

    return {
      'totalEvents': totalEvents,
      'totalParticipants': totalParticipants,
      'upcomingEvents': upcomingEvents,
      'pastEvents': pastEvents,
      'averageParticipants': averageParticipants,
      'categoryBreakdown': categoryBreakdown,
      'totalComments': totalComments,
    };
  }

  // Get events by location (for local discovery)
  List<EventModel> getEventsByLocation(String city) {
    return _events.where((e) => 
      e.location.toLowerCase().contains(city.toLowerCase())
    ).toList();
  }

  // Get events by category
  List<EventModel> getEventsByCategory(EventCategory category) {
    return _events.where((e) => e.category == category).toList();
  }

  // Get popular events (by participant count)
  List<EventModel> getPopularEvents({int limit = 10}) {
    final sortedEvents = List<EventModel>.from(_events)
      ..sort((a, b) => b.participants.length.compareTo(a.participants.length));
    
    return sortedEvents.take(limit).toList();
  }

  // Get recent events
  List<EventModel> getRecentEvents({int limit = 10}) {
    final sortedEvents = List<EventModel>.from(_events)
      ..sort((a, b) => b.date.compareTo(a.date));
    
    return sortedEvents.take(limit).toList();
  }

  // Search events
  List<EventModel> searchEvents(String query) {
    final lowercaseQuery = query.toLowerCase();
    
    return _events.where((event) =>
      event.name.toLowerCase().contains(lowercaseQuery) ||
      event.description.toLowerCase().contains(lowercaseQuery) ||
      event.location.toLowerCase().contains(lowercaseQuery) ||
      event.organizerName.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (!value) {
      notifyListeners();
    }

  }

  void _setError(String? message) {
    _error = message;
    WidgetsBinding.instance.addPostFrameCallback((_) {
    notifyListeners();
  });(); 
  }
}
