import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';
import 'package:dailyfuel_fyp/screens/user/event_details_screen.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/utils/category_utils.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({Key? key}) : super(key: key);

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEvents();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final eventService = Provider.of<EventService>(context, listen: false);
      await eventService.loadEvents();
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final userId = authService.currentUser!.id;
    
    final upcomingEvents = eventService.getUpcomingEvents();
    final myEvents = eventService.getEventsJoinedByUser(userId);
    
    return ScaffoldMessenger(
      key: _scaffoldMessengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Community Events'),
          actions: [
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'About Community Events',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('About Community Events'),
                    content: const Text(
                      'This page lets you discover, join, and manage community events. '
                      'Browse upcoming events, see the ones you have joined, or explore by category. '
                      'Participate in events to connect with others Physically! Joining an event will sign you up for entry at the specified location'
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ],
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
              Tab(text: 'Upcoming'),
              Tab(text: 'My Events'),
              Tab(text: 'Categories'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  // Upcoming events tab
                  _buildEventsList(
                    context: context,
                    events: upcomingEvents,
                    emptyMessage: 'No upcoming events available',
                    emptySubtitle: 'Check back later for new events',
                    eventService: eventService,
                    authService: authService,
                  ),
                  // My events tab
                  _buildEventsList(
                    context: context,
                    events: myEvents,
                    emptyMessage: 'You haven\'t joined any events yet',
                    emptySubtitle: 'Browse upcoming events to participate',
                    eventService: eventService,
                    authService: authService,
                  ),
                  // Categories tab
                  _buildCategoriesGrid(context, eventService, authService),
                ],
              ),
      ),
    );
  }
  
  Widget _buildEventsList({
    required BuildContext context,
    required List<EventModel> events,
    required String emptyMessage,
    required String emptySubtitle,
    required EventService eventService,
    required AuthService authService,
  }) {
    if (events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_busy,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              emptySubtitle,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: events.length,
        itemBuilder: (context, index) {
          final event = events[index];
          return _buildEventCard(context, event, eventService, authService);
        },
      ),
    );
  }
  
  Widget _buildEventCard(BuildContext context, EventModel event, EventService eventService, AuthService authService) {
  final userId = authService.currentUser!.id;
  final bool isJoined = event.participants.any((p) => p.uid == userId);

  return Card(
    margin: const EdgeInsets.only(bottom: 16),
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    child: InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EventDetailsScreen(event: event),
          ),
        ).then((_) => _loadEvents()); // Refresh after returning from details
      },
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event image
          if (event.imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: Image.network(
                event.imageUrl,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 160,
                  color: Colors.grey[200],
                  child: const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                ),
              ),
            )
          else
            Container(
              height: 160,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFE0E0E0),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: const Center(
                child: Icon(Icons.event, size: 48, color: Colors.grey),
              ),
            ),
          // Event header with category badge
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getCategoryColor(event.category).withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _getCategoryIcon(event.category),
                  color: _getCategoryColor(event.category),
                ),
                const SizedBox(width: 8),
                Text(
                  _getCategoryName(event.category),
                  style: TextStyle(
                    color: _getCategoryColor(event.category),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (isJoined)
                  Chip(
                    label: const Text('Joined'),
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 12,
                    ),
                  ),
              ],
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
                  event.name,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),

                // Description
                Text(
                  event.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),

                // Date and location
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('E, MMM d • h:mm a').format(event.date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 16,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      event.location,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Organization and participation
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            future: FirebaseFirestore.instance.collection('users').doc(event.organizerId).get(),
                            builder: (context, snapshot) {
                              String? imageUrl;
                              String? name = event.organizerName;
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
                                  SizedBox(
                                    width: 90,
                                    child: Text(
                                      name ?? event.organizerName,
                                      style: Theme.of(context).textTheme.bodySmall,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.people,
                          size: 16,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${event.participants.length}${event.maxParticipants > 0 ? '/${event.maxParticipants}' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                // Join/Leave button
                Row(
                  children: [
                    Expanded(
                      child: isJoined
                          ? ElevatedButton.icon(
                              onPressed: () async {
                                await eventService.leaveEvent(event.id, userId);
                                await _loadEvents();
                                _scaffoldMessengerKey.currentState?.showSnackBar(
                                  const SnackBar(
                                    content: Text('You have left the event.'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.exit_to_app),
                              label: const Text('Leave Event'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: () async {
                                await eventService.joinEvent(event.id, authService.currentUser!);
                                await _loadEvents();
                                _scaffoldMessengerKey.currentState?.showSnackBar(
                                  const SnackBar(
                                    content: Text('Successfully joined the event!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.event_available),
                              label: const Text('Join Event'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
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
  
  Widget _buildCategoriesGrid(BuildContext context, EventService eventService, AuthService authService) {
    final categories = CategoryUtils.getEventCategories().map((category) => {
      'name': CategoryUtils.getEventCategoryName(category),
      'category': category,
      'icon': CategoryUtils.getEventCategoryIcon(category),
      'color': CategoryUtils.getEventCategoryColor(category),
    }).toList();
    
    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          return _buildCategoryCard(
            context,
            category['name'] as String,
            category['category'] as EventCategory,
            category['icon'] as IconData,
            category['color'] as Color,
            eventService,
            authService,
          );
        },
      ),
    );
  }
  
  Widget _buildCategoryCard(BuildContext context, String name, EventCategory category, IconData icon, Color color, EventService eventService, AuthService authService) {
    final categoryEvents = eventService.getEventsForCategory(category);
    
    return Card(
      color: color.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          _showCategoryEvents(context, name, category, eventService, authService);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 36,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                name,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '${categoryEvents.length} events',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  void _showCategoryEvents(BuildContext context, String categoryName, EventCategory category, EventService eventService, AuthService authService) {
    final categoryEvents = eventService.getEventsForCategory(category);
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(categoryName),
          ),
          body: _buildEventsList(
            context: context,
            events: categoryEvents,
            emptyMessage: 'No $categoryName events available',
            emptySubtitle: 'Check back later for new events',
            eventService: eventService,
            authService: authService,
          ),
        ),
      ),
    );
  }
  
  Color _getCategoryColor(EventCategory category) {
    return CategoryUtils.getEventCategoryColor(category);
  }
  
  IconData _getCategoryIcon(EventCategory category) {
    return CategoryUtils.getEventCategoryIcon(category);
  }
  
  String _getCategoryName(EventCategory category) {
    return CategoryUtils.getEventCategoryName(category);
  }
}