import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationEventDetailsScreen extends StatefulWidget {
  final EventModel event;

  const OrganizationEventDetailsScreen({
    Key? key,
    required this.event,
  }) : super(key: key);

  @override
  State<OrganizationEventDetailsScreen> createState() => _OrganizationEventDetailsScreenState();
}

class _OrganizationEventDetailsScreenState extends State<OrganizationEventDetailsScreen> {
  EventModel? _event;
  bool _isLoading = false;
  bool _showParticipants = false;
  String _participantSearch = '';

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  Future<void> _deleteEvent() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final eventService = Provider.of<EventService>(context, listen: false);
      await eventService.deleteEvent(_event!.id);
      
      if (!mounted) return;
      
      // Show success and navigate back
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Event deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete event: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showDeleteConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text(
            'Are you sure you want to delete this event? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteEvent();
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_event == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    final isPast = _event!.isPast;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_event!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: _showDeleteConfirmationDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _event!.name,
                              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Chip(
                            label: Text(isPast ? 'Past' : 'Upcoming'),
                            backgroundColor: isPast
                                ? Colors.grey.withOpacity(0.3)
                                : Theme.of(context).colorScheme.primary.withOpacity(0.2),
                            labelStyle: TextStyle(
                              color: isPast ? Colors.grey[700] : Theme.of(context).colorScheme.primary,
                              fontSize: 12,
                            ),
                          ),
                        ],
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
                      
                      // Participants section
                      Row(
                        children: [
                          Text(
                            'Participants',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _event!.maxParticipants > 0 
                                ? '${_event!.participants.length}/${_event!.maxParticipants}'
                                : '${_event!.participants.length}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _showParticipants = !_showParticipants;
                              });
                            },
                            child: Text(_showParticipants ? 'Hide List' : 'Show List'),
                          ),
                        ],
                      ),
                      // Participant search bar
                      if (_showParticipants)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextField(
                            onChanged: (val) => setState(() => _participantSearch = val),
                            decoration: const InputDecoration(
                              hintText: 'Search participants...',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(),
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      
                      // Participants list
                      if (_showParticipants)
                        _event!.participants.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Text('No participants yet'),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _event!.participants
                                    .where((p) => _participantSearch.isEmpty || p.name.toLowerCase().contains(_participantSearch.toLowerCase()))
                                    .length,
                                itemBuilder: (context, index) {
                                  final filtered = _event!.participants
                                      .where((p) => _participantSearch.isEmpty || p.name.toLowerCase().contains(_participantSearch.toLowerCase()))
                                      .toList();
                                  final participant = filtered[index];
                                  return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                                    future: FirebaseFirestore.instance.collection('users').doc(participant.uid).get(),
                                    builder: (context, snapshot) {
                                      String? imageUrl = participant.profileImageUrl;
                                      String? name = participant.name;
                                      if (snapshot.hasData && snapshot.data!.exists) {
                                        final data = snapshot.data!.data();
                                        imageUrl = data?['profileImageUrl'] ?? imageUrl;
                                        name = data?['name'] ?? name;
                                      }
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: (imageUrl != null && imageUrl.isNotEmpty)
                                            ? CircleAvatar(
                                                backgroundImage: NetworkImage(imageUrl),
                                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                              )
                                            : CircleAvatar(
                                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                                child: Text(
                                                  name != null && name.isNotEmpty ? name[0].toUpperCase() : '?',
                                                  style: TextStyle(
                                                    color: Theme.of(context).colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                        title: Text(name ?? participant.name),
                                        trailing: const Text('Joined'),
                                      );
                                    },
                                  );
                                },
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
                      
                      // Comments list
                      if (_event!.comments.isEmpty)
                        const Text('No comments yet')
                      else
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
          
          // Loading indicator
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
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
