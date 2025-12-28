import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/screens/auth/login_screen.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:intl/intl.dart';
import 'package:dailyfuel_fyp/models/user_model.dart';
import 'package:dailyfuel_fyp/utils/theme.dart';
import 'package:dailyfuel_fyp/screens/user/personalization_screen.dart';
import 'package:dailyfuel_fyp/screens/user/social_features_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  bool _isEditing = false;
  bool _isLoading = false;
  File? _newProfileImage;
  final ImagePicker _picker = ImagePicker();
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _loadUserData() {
    final authService = Provider.of<AuthService>(context, listen: false);
    _nameController.text = authService.currentUser!.name;
  }

  Future<void> _updateProfile() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      try {
        final authService = Provider.of<AuthService>(context, listen: false);
        await authService.updateUserProfile(
          name: _nameController.text.trim(),
        );
        
        setState(() {
          _isEditing = false;
          _isLoading = false;
        });
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update profile: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.signOut();
      
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to sign out: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _pickAndUploadImage(String userId) async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() { _isUploadingImage = true; });
      final file = File(pickedFile.path);
      final fileName = 'profile_images/${DateTime.now().millisecondsSinceEpoch}_$userId.jpg';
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
    final authService = Provider.of<AuthService>(context);
    if (!authService.isAuthenticated) {
    return const SizedBox.shrink();
  }
    final user = authService.currentUser!;
    final habitService = Provider.of<HabitService>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile header with image picker
            GestureDetector(
              onTap: _isUploadingImage ? null : () => _pickAndUploadImage(user.id),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    backgroundImage: user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty
                        ? NetworkImage(user.profileImageUrl!)
                        : null,
                    child: user.profileImageUrl == null || user.profileImageUrl!.isEmpty
                        ? Text(
                            user.name[0].toUpperCase(),
                            style: TextStyle(
                              fontSize: 40,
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
                      bottom: 4,
                      right: 4,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.camera_alt, size: 18, color: Colors.grey),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Edit profile form
            if (_isEditing)
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _isEditing = false;
                                    _nameController.text = user.name;
                                  });
                                },
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _updateProfile,
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Save'),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  Text(
                    user.name,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    user.email,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            const SizedBox(height: 32),
            
            // Stats
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Stats',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildStatRow('Impact Points', '${user.points}', Icons.eco),
                    const Divider(),
                    _buildStatRow('Habits Tracked', '${habitService.habits.length}', Icons.list_alt),
                    const Divider(),
                    _buildStatRow('Events Joined', '${user.joinedEvents.length}', Icons.event),
                  ],
                ),
              ),
            ),
            // Move Point History Button here
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _showPointHistorySheet(context, user),
              icon: const Icon(Icons.history),
              label: const Text('Point History'),
            ),
            const SizedBox(height: 24),
            
            // Theme Settings
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'App Settings',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildThemeToggle(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Recent Events Joined
            _RecentEventsJoined(userJoinedEvents: user.joinedEvents),
            const SizedBox(height: 24),
            
            // Additional Features
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Additional Features',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureButton(
                      'Personalization Settings (AI-powered)',
                      Icons.settings,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PersonalizationScreen(),
                        ),
                      ),
                    ),
                    _buildFeatureButton(
                      'Social Features (coming soon)',
                      Icons.people,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SocialFeaturesScreen(comingSoon: true),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Logout button
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _signOut,
              icon: const Icon(Icons.logout),
              label: const Text('Sign Out'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            // Point History Button
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggle() {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        return Row(
          children: [
            Icon(
              themeService.isDarkMode ? Icons.dark_mode : Icons.light_mode,
              size: 20,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(width: 8),
            Text(
              'Theme',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Spacer(),
            DropdownButton<String>(
              value: themeService.getThemeModeName(),
              items: ['Light', 'Dark', 'System'].map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  switch (newValue) {
                    case 'Light':
                      themeService.setThemeMode(ThemeMode.light);
                      break;
                    case 'Dark':
                      themeService.setThemeMode(ThemeMode.dark);
                      break;
                    case 'System':
                      themeService.setThemeMode(ThemeMode.system);
                      break;
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureButton(String title, IconData icon, VoidCallback onPressed) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onPressed,
    );
  }

  void _showPointHistorySheet(BuildContext context, UserModel user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _PointHistorySheet(pointHistory: user.pointHistory),
    );
  }
}

class _PointHistorySheet extends StatefulWidget {
  final List<PointHistoryEntry> pointHistory;
  const _PointHistorySheet({required this.pointHistory});

  @override
  State<_PointHistorySheet> createState() => _PointHistorySheetState();
}

class _PointHistorySheetState extends State<_PointHistorySheet> {
  String _filter = '7d';

  List<PointHistoryEntry> get _filteredHistory {
    final now = DateTime.now();
    Duration duration;
    switch (_filter) {
      case '7d':
        duration = const Duration(days: 7);
        break;
      case '30d':
        duration = const Duration(days: 30);
        break;
      default:
        duration = const Duration(days: 3650); // All time
    }
    return widget.pointHistory
        .where((entry) => entry.points != 0)
        .where((entry) => now.difference(entry.date) <= duration)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Icon(Icons.history),
                const SizedBox(width: 8),
                Text('Point History', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                DropdownButton<String>(
                  value: _filter,
                  items: const [
                    DropdownMenuItem(value: '7d', child: Text('Last 7 days')),
                    DropdownMenuItem(value: '30d', child: Text('Last 30 days')),
                    DropdownMenuItem(value: 'all', child: Text('All time')),
                  ],
                  onChanged: (val) => setState(() => _filter = val ?? '7d'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_filteredHistory.isEmpty)
              const Center(child: Text('No point activity in this period.'))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredHistory.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final entry = _filteredHistory[index];
                  return Row(
                    children: [
                      Icon(
                        entry.points > 0 ? Icons.add_circle : Icons.remove_circle,
                        color: entry.points > 0 ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${entry.reason} (${DateFormat('MMM d, y – h:mm a').format(entry.date)})',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        '${entry.points > 0 ? '+' : ''}${entry.points}',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: entry.points > 0 ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _RecentEventsJoined extends StatelessWidget {
  final List<String> userJoinedEvents;
  const _RecentEventsJoined({required this.userJoinedEvents});

  @override
  Widget build(BuildContext context) {
    final eventService = Provider.of<EventService>(context);
    final events = eventService.events
        .where((e) => userJoinedEvents.contains(e.id))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final recentEvents = events.take(3).toList();
    if (recentEvents.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'No events joined yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Events Joined',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...recentEvents.map((event) => ListTile(
                  leading: const Icon(Icons.event),
                  title: Text(event.name),
                  subtitle: Text(DateFormat.yMMMd().format(event.date)),
                )),
          ],
        ),
      ),
    );
  }
}

class _PointHistoryList extends StatelessWidget {
  final List<PointHistoryEntry> pointHistory;
  const _PointHistoryList({required this.pointHistory});

  @override
  Widget build(BuildContext context) {
    if (pointHistory.isEmpty) {
      return const Center(child: Text('No activity yet.'));}
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Activity History', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pointHistory.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final entry = pointHistory[index];
                return Row(
                  children: [
                    Icon(
                      entry.points > 0 ? Icons.add_circle : Icons.remove_circle,
                      color: entry.points > 0 ? Colors.green : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${entry.reason} (${DateFormat('MMM d, y – h:mm a').format(entry.date)})',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      '${entry.points > 0 ? '+' : ''}${entry.points}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: entry.points > 0 ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}