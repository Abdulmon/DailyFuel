import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';
import 'package:dailyfuel_fyp/screens/auth/login_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/create_event_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/event_details_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/challenge_management_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/verification_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/content_moderation_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/analytics_dashboard_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/add_educational_content_screen.dart';
import 'package:dailyfuel_fyp/screens/organization/organization_educational_content_screen.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:dailyfuel_fyp/utils/theme.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class OrganizationHomeScreen extends StatefulWidget {
  const OrganizationHomeScreen({Key? key}) : super(key: key);

  @override
  State<OrganizationHomeScreen> createState() => _OrganizationHomeScreenState();
}

class _OrganizationHomeScreenState extends State<OrganizationHomeScreen> {
  bool _isLoading = true;
  File? _newProfileImage;
  final ImagePicker _picker = ImagePicker();
  bool _isUploadingImage = false;
  
  @override
  void initState() {
    super.initState();
    _loadEvents();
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

  Future<void> _signOut() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.signOut();

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _pickAndUploadImage(String orgId) async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() { _isUploadingImage = true; });
      final file = File(pickedFile.path);
      final fileName = 'profile_images/${DateTime.now().millisecondsSinceEpoch}_$orgId.jpg';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      final uploadTask = await ref.putFile(file);
      final imageUrl = await uploadTask.ref.getDownloadURL();
      final authService = Provider.of<AuthService>(context, listen: false);
      final oldImageUrl = authService.currentUser?.profileImageUrl;
      await authService.updateUserProfile(profileImageUrl: imageUrl);
      // Delete old image if it exists and is not empty
      if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
        try {
          final oldRef = FirebaseStorage.instance.refFromURL(oldImageUrl);
          await oldRef.delete();
        } catch (e) {
          // Ignore errors (e.g., file not found)
        }
      }
      setState(() {
        _isUploadingImage = false;
        _newProfileImage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile image updated!'), backgroundColor: Colors.green),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context);
    final authService = Provider.of<AuthService>(context);
    if (!authService.isAuthenticated) {
    return const SizedBox.shrink(); 
}
    final organization = authService.currentUser!;
    final organizationEvents = eventService.getEventsCreatedByOrganization(organization.id);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Organization Dashboard'),
        actions: [
          Consumer<ThemeService>(
            builder: (context, themeService, child) {
              return IconButton(
                icon: Icon(
                  themeService.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: () => themeService.toggleTheme(),
                tooltip: 'Toggle Theme',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadEvents,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Organization welcome
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingImage ? null : () => _pickAndUploadImage(organization.id),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                backgroundImage: organization.profileImageUrl != null && organization.profileImageUrl!.isNotEmpty
                                    ? NetworkImage(organization.profileImageUrl!)
                                    : null,
                                child: organization.profileImageUrl == null || organization.profileImageUrl!.isEmpty
                                    ? Text(
                                        organization.name[0].toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      )
                                    : null,
                              ),
                              if (_isUploadingImage)
                                const Positioned.fill(
                                  child: ColoredBox(
                                    color: Colors.black26,
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                ),
                              if (!_isUploadingImage)
                                const Positioned(
                                  bottom: 2,
                                  right: 2,
                                  child: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Colors.white,
                                    child: Icon(Icons.camera_alt, size: 14, color: Colors.grey),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                organization.name,
                                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                organization.email,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    
                    // Events stats
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Events',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _buildStatCard(
                                  context,
                                  'Total Events',
                                  '${organizationEvents.length}',
                                  Icons.event,
                                  Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 16),
                                _buildStatCard(
                                  context,
                                  'Upcoming',
                                  '${organizationEvents.where((e) => e.date.isAfter(DateTime.now())).length}',
                                  Icons.event_available,
                                  Colors.green,
                                ),
                                const SizedBox(width: 16),
                                _buildStatCard(
                                  context,
                                  'Past',
                                  '${organizationEvents.where((e) => e.date.isBefore(DateTime.now())).length}',
                                  Icons.event_busy,
                                  Colors.orange,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Quick actions
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Main Actions',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const CreateEventScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.add),
                                    label: const Text('Create Event'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const ChallengeManagementScreen(),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.emoji_events),
                                    label: const Text('View Challenges'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Organization Features
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Organization Features',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildFeatureButton(
                              'Organization Verification',
                              Icons.verified,
                              () => showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Coming Soon'),
                                  content: const Text('Organization verification is coming soon!'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pop(),
                                      child: const Text('OK'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            _buildFeatureButton(
                              'Content Moderation',
                              Icons.admin_panel_settings,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ContentModerationScreen(),
                                ),
                              ),
                            ),
                            _buildFeatureButton(
                              'Add Educational Content',
                              Icons.menu_book,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AddEducationalContentScreen(),
                                ),
                              ),
                            ),
                            _buildFeatureButton(
                              'View My Content',
                              Icons.library_books,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OrganizationEducationalContentScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Events list
                    Row(
                      children: [
                        Text(
                          'Your Events',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _loadEvents,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    if (organizationEvents.isEmpty)
                      Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_busy,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No events created yet',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Create your first event to engage the community',
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: organizationEvents.length,
                        itemBuilder: (context, index) {
                          final event = organizationEvents[index];
                          return _buildEventCard(context, event);
                        },
                      ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const CreateEventScreen(),
            ),
          );
        },
        label: const Text('New Event'),
        icon: const Icon(Icons.add),
      ),
    );
  }
  
  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: color,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildEventCard(BuildContext context, EventModel event) {
    final isPast = event.date.isBefore(DateTime.now());
    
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
              builder: (_) => OrganizationEventDetailsScreen(event: event),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event header with category and status badge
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
                  
                  // Participants
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.people,
                            size: 16,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${event.participants.length} participants',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.comment,
                            size: 16,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${event.comments.length} comments',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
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

  Widget _buildFeatureButton(String title, IconData icon, VoidCallback onPressed) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onPressed,
    );
  }
}