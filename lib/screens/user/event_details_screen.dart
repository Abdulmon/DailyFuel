import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventDetailsScreen extends StatefulWidget {
  final EventModel event;

  const EventDetailsScreen({
    Key? key,
    required this.event,
  }) : super(key: key);

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  final _commentController = TextEditingController();
  EventModel? _event;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _joinEvent() async {
    final eventService = Provider.of<EventService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final user = authService.currentUser!;
    setState(() {
      _isLoading = true;
    });

    try {
      await eventService.joinEvent(_event!.id, user);
      if (!mounted) return;
      // Update local event data
      final updatedEvent = eventService.events.firstWhere((e) => e.id == _event!.id);
      setState(() {
        _event = updatedEvent;
      });
      // Add points for joining
      authService.addPoints(25);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully joined the event!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _leaveEvent() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final eventService = Provider.of<EventService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser!;
      await eventService.leaveEvent(_event!.id, user.id);

      // Deduct points for leaving
      authService.addPoints(-10, reason: 'Left event');

      // Update local event data
      final updatedEvent = eventService.events.firstWhere((e) => e.id == _event!.id);
      setState(() {
        _event = updatedEvent;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have left the event'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to leave: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _addComment() async {
    final commentText = _commentController.text.trim();
    if (commentText.isEmpty) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final eventService = Provider.of<EventService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser!;
      
      final comment = CommentModel(
        id: const Uuid().v4(),
        userId: user.id,
        userName: user.name,
        profileImageUrl: user.profileImageUrl,
        content: commentText,
        createdAt: DateTime.now(),
      );
      
      await eventService.addComment(_event!.id, comment);
      
      // Update local event data
      final updatedEvent = eventService.events.firstWhere((e) => e.id == _event!.id);
      setState(() {
        _event = updatedEvent;
        _commentController.clear();
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment added successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add comment: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_event == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    final eventService = Provider.of<EventService>(context);
    final authService = Provider.of<AuthService>(context);
    final userId = authService.currentUser!.id;
    
    final isJoined = _event!.participants.contains(userId);
    final isPast = _event!.isPast;
    final isFull = _event!.isFull;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_event!.name),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Event details
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Event image
                if (_event!.imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(0),
                      topRight: Radius.circular(0),
                    ),
                    child: Image.network(
                      _event!.imageUrl,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 200,
                        color: Colors.grey[200],
                        child: const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.grey[200],
                    child: const Center(
                      child: Icon(Icons.event, size: 60, color: Colors.grey),
                    ),
                  ),
                
                // Event banner with category
                Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _getCategoryColor(_event!.category).withOpacity(0.2),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _getCategoryIcon(_event!.category),
                          size: 48,
                          color: _getCategoryColor(_event!.category),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getCategoryName(_event!.category),
                          style: TextStyle(
                            color: _getCategoryColor(_event!.category),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Event details
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        _event!.name,
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Organization (with profile image)
                      FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        future: FirebaseFirestore.instance.collection('users').doc(_event!.organizerId).get(),
                        builder: (context, snapshot) {
                          String? imageUrl;
                          String? name = _event!.organizerName;
                          if (snapshot.hasData && snapshot.data!.exists) {
                            final data = snapshot.data!.data();
                            imageUrl = data?['profileImageUrl'];
                            name = data?['name'] ?? name;
                          }
                          return Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                                    ? NetworkImage(imageUrl)
                                    : null,
                                child: (imageUrl == null || imageUrl.isEmpty)
                                    ? Text(
                                        name != null && name.isNotEmpty ? name[0].toUpperCase() : '?',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Organized by ${name ?? _event!.organizerName}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      
                      // Date and time
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Date and Time',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                DateFormat('EEEE, MMMM d, y • h:mm a').format(_event!.date),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Location
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Location',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                _event!.location,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Participants
                      Row(
                        children: [
                          Icon(
                            Icons.people,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Participants',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_event!.participants.length}${_event!.maxParticipants > 0 ? ' of ${_event!.maxParticipants}' : ''} joined',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Description
                      Text(
                        'About This Event',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _event!.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 32),
                      
                      // Comments section
                      Text(
                        'Comments',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Comment form
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _commentController,
                              decoration: const InputDecoration(
                                hintText: 'Add a comment...',
                                border: OutlineInputBorder(),
                              ),
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _isLoading ? null : _addComment,
                            icon: _isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Comments list
                      if (_event!.comments.isEmpty)
                        const Text('No comments yet. Be the first to comment!'),
                      if (_event!.comments.isNotEmpty)
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _event!.comments.length,
                          separatorBuilder: (context, index) => const Divider(),
                          itemBuilder: (context, index) {
                            final comment = _event!.comments[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                                future: FirebaseFirestore.instance.collection('users').doc(comment.userId).get(),
                                builder: (context, snapshot) {
                                  String? imageUrl;
                                  String? name = comment.userName;
                                  if (snapshot.hasData && snapshot.data!.exists) {
                                    final data = snapshot.data!.data();
                                    imageUrl = data?['profileImageUrl'];
                                    name = data?['name'] ?? name;
                                  }
                                  if (imageUrl != null && imageUrl.isNotEmpty) {
                                    return CircleAvatar(
                                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                      backgroundImage: NetworkImage(imageUrl),
                                    );
                                  } else {
                                    return CircleAvatar(
                                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                      child: Text(
                                        name != null && name.isNotEmpty ? name[0].toUpperCase() : '',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                              title: Text(comment.userName),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(comment.content),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('MMM d, y • h:mm a').format(comment.createdAt),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // REMOVE: Join/Leave button at the bottom
        ],
      ),
    );
  }
  
  Color _getCategoryColor(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return Colors.blue;
      case EventCategory.treePlanting:
        return Colors.green;
      case EventCategory.workshop:
        return Colors.amber;
      case EventCategory.awareness:
        return Colors.purple;
      case EventCategory.fundraiser:
        return Colors.red;
      case EventCategory.other:
        return Colors.grey;
    }
  }
  
  IconData _getCategoryIcon(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return Icons.cleaning_services;
      case EventCategory.treePlanting:
        return Icons.park;
      case EventCategory.workshop:
        return Icons.school;
      case EventCategory.awareness:
        return Icons.campaign;
      case EventCategory.fundraiser:
        return Icons.volunteer_activism;
      case EventCategory.other:
        return Icons.more_horiz;
    }
  }
  
  String _getCategoryName(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return 'Cleanup';
      case EventCategory.treePlanting:
        return 'Tree Planting';
      case EventCategory.workshop:
        return 'Workshop';
      case EventCategory.awareness:
        return 'Awareness';
      case EventCategory.fundraiser:
        return 'Fundraiser';
      case EventCategory.other:
        return 'Other';
    }
  }
}