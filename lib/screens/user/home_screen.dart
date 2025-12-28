import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:dailyfuel_fyp/screens/user/habit_details_screen.dart';
import 'package:dailyfuel_fyp/screens/user/insights_screen.dart';
import 'package:dailyfuel_fyp/screens/user/profile_screen.dart';
import 'package:dailyfuel_fyp/screens/user/events_screen.dart';
import 'package:dailyfuel_fyp/screens/user/challenges_screen.dart';
import 'package:dailyfuel_fyp/screens/user/rewards_screen.dart';
import 'package:dailyfuel_fyp/screens/user/educational_content_screen.dart';
import 'package:dailyfuel_fyp/screens/user/educational_content_rating_screen.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/reward_service.dart';
import 'package:dailyfuel_fyp/models/reward_model.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/widgets/habit_card.dart';
import 'package:dailyfuel_fyp/widgets/badge_unlock_popup.dart';
import 'package:dailyfuel_fyp/utils/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _dataInitialized = false;
  final List<String> _categories = ['All', 'Environmental', 'Health', 'Social', 'Custom'];
  String _selectedCategory = 'All';
  Set<String> _dismissedRecommendations = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when dependencies change (e.g., after login)
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.isAuthenticated && !authService.isOrganization) {
      // Reset initialization flag when user changes
      if (!_dataInitialized) {
        _initData();
      }
    } else {
      // Reset flag when user is not authenticated
      _dataInitialized = false;
    }
  }

  Future<void> _initData({bool forceRefresh = false}) async {
    // Don't reload if data is already initialized and not forcing refresh
    if (_dataInitialized && !forceRefresh) {
      print('Data already initialized, skipping reload');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final habitService = Provider.of<HabitService>(context, listen: false);
      final eventService = Provider.of<EventService>(context, listen: false);
      final challengeService = Provider.of<ChallengeService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      
      print('Initializing data for user: ${authService.currentUser?.id}');
      
      // Initialize services with timeout
      await Future.wait([
        habitService.initializeHabits(authService.currentUser!.id),
        eventService.loadEvents(),
        challengeService.loadAllChallenges(),
      ]).timeout(const Duration(seconds: 30));
      
      if (authService.isAuthenticated) {
        await challengeService.loadUserChallenges(authService.currentUser!.id);
      }

      print('Data initialization completed successfully');
      _dataInitialized = true;
    } catch (e) {
      print('Error initializing data: $e');
      // Don't set error here, let individual services handle their errors
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    
    // Only refresh data when returning to home screen if data hasn't been initialized
    if (index == 0 && !_dataInitialized) {
      _initData();
    }
  }

  // Method to manually refresh data (called from other screens)
  void refreshData() {
    _dataInitialized = false;
    _initData();
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return const ChallengesScreen();
      case 2:
        return const RewardsScreen();
      case 3:
        return const EducationalContentScreen();
      case 4:
        return const InsightsScreen();
      default:
        return _buildHomeContent();
    }
  }

  Widget _buildHomeContent() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading your habits...'),
          ],
        ),
      );
    }

    final habitService = Provider.of<HabitService>(context);
    final eventService = Provider.of<EventService>(context);
    final challengeService = Provider.of<ChallengeService>(context);
    final authService = Provider.of<AuthService>(context);
    
    // Error handling
    final String? errorMsg = habitService.error ?? eventService.error ?? challengeService.error;
    if (errorMsg != null && errorMsg.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(errorMsg, style: const TextStyle(color: Colors.red, fontSize: 18)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _initData(forceRefresh: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Check if user is authenticated and not an organization
    if (!authService.isAuthenticated || authService.currentUser == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('Please sign in to view your habits.'),
          ],
        ),
      );
    }
    if (authService.isOrganization) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.business, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('Organization accounts cannot track habits.'),
          ],
        ),
      );
    }

    final user = authService.currentUser!;
    // Filter habits by selected category
    List<HabitModel> displayHabits = _selectedCategory == 'All'
        ? habitService.habits
        : habitService.habits.where((habit) => habit.category == _selectedCategory).toList();

    // Recommended Habits Section
    return RefreshIndicator(
      onRefresh: () => _initData(forceRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<List<HabitModel>>(
              future: habitService.getRecommendedHabits(user.id, limit: 5),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final userHabits = habitService.habits;
                final recommended = (snapshot.data ?? [])
                    .where((h) =>
                        !_dismissedRecommendations.contains(h.id) &&
                        !userHabits.any((uh) => uh.name.toLowerCase() == h.name.toLowerCase() && uh.category == h.category))
                    .toList();
                if (recommended.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text('No personalized recommendations available yet. Try adding more habits or updating your preferences!', style: TextStyle(color: Colors.grey[700])),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                      child: Text('Recommended for You', style: Theme.of(context).textTheme.titleLarge),
                    ),
                    SizedBox(
                      height: 205,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 0),
                        itemCount: recommended.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, idx) {
                          final habit = recommended[idx];
                          return Stack(
                            children: [
                              Card(
                                elevation: 2,
                                child: Container(
                                  width: 220,
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(habit.name, style: Theme.of(context).textTheme.titleMedium),
                                      const SizedBox(height: 8),
                                      Text(habit.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                                      const Spacer(),
                                      Row(
                                        children: [
                                          Icon(Icons.category, size: 16, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(habit.category, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        onPressed: () async {
                                          final alreadyExists = habitService.habits.any((h) => h.name.toLowerCase() == habit.name.toLowerCase() && h.category == habit.category);
                                          if (alreadyExists) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('You already have this habit!'), backgroundColor: Colors.orange),
                                              );
                                            }
                                            return;
                                          }
                                          await habitService.addHabit(habit.copyWith(userId: user.id, createdAt: DateTime.now()));
                                          if (context.mounted) {
                                            if (habitService.error != null && habitService.error!.isNotEmpty) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text(habitService.error!), backgroundColor: Colors.orange),
                                              );
                                              habitService.clearError(); // Clear error after showing
                                            } else {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Habit "${habit.name}" added to your list!'), backgroundColor: Colors.green),
                                              );
                                              setState(() {}); // Refresh recommendations
                                            }
                                          }
                                        },
                                        child: const Text('Add Habit'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  tooltip: 'Not interested',
                                  onPressed: () {
                                    setState(() {
                                      _dismissedRecommendations.add(habit.id);
                                    });
                                    setState(() {}); // Refresh recommendations
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            // User welcome
            Text(
              'Hello, ${user.name}!',
              style: Theme.of(context).textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Track your sustainable habits',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            // Points display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events, color: Colors.green, size: 32),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Points', style: TextStyle(fontSize: 16, color: Colors.green)),
                      const SizedBox(height: 4),
                      Text(
                        '${user.points}',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Habits list
            if (displayHabits.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.hourglass_empty, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      const Text('No habits found. Add a new habit to get started!'),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayHabits.length + 1, // +1 for the add button
                itemBuilder: (context, index) {
                  if (index == displayHabits.length) {
                    // Add habit button at the end
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: ElevatedButton.icon(
                          onPressed: () => _showAddHabitBottomSheet(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Habit'),
                        ),
                      ),
                    );
                  }
                  final habit = displayHabits[index];
                  return HabitCard(
                    habit: habit,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HabitDetailsScreen(habit: habit),
                        ),
                      );
                    },
                    onComplete: () async {
                      final habitService = Provider.of<HabitService>(context, listen: false);
                      final authService = Provider.of<AuthService>(context, listen: false);
                      Map<String, dynamic>? envMetrics;
                      if (habit.category == 'Environmental') {
                        envMetrics = await _showEnvironmentalMetricsDialog(context);
                        if (envMetrics == null) return; // User cancelled
                      }
                      final pointsAwarded = await habitService.markHabitAsCompleted(
                        habit.id,
                        authService.currentUser!,
                        envMetrics: envMetrics,
                        authService: authService,
                      );
                      // Check for new badges using centralized system
                      final userId = authService.currentUser!.id;
                      final badgeSnapshot = await FirebaseFirestore.instance.collection('badges').get();
                      final allBadges = badgeSnapshot.docs.map((doc) => BadgeModel.fromMap(doc.data())).toList();
                      final unlockedSnapshot = await FirebaseFirestore.instance.collection('users').doc(userId).collection('unlocked_badges').get();
                      final unlockedIds = unlockedSnapshot.docs.map((doc) => doc.id).toSet();
                      // Find badges that were just unlocked (unlockedAt within last 10 seconds)
                      final now = DateTime.now();
                      final newBadges = <BadgeModel>[];
                      for (final doc in unlockedSnapshot.docs) {
                        final unlockedAt = (doc.data()['unlockedAt'] as Timestamp).toDate();
                        if (now.difference(unlockedAt).inSeconds < 10) {
                          final badge = allBadges.firstWhere(
                            (b) => b.id == doc.id,
                            orElse: () => BadgeModel(
                              id: doc.id,
                              name: 'Unknown Badge',
                              description: '',
                              iconName: '',
                              category: '',
                              requiredPoints: 0,
                            ),
                          );
                          if (badge.name != 'Unknown Badge') newBadges.add(badge);
                        }
                      }
                      if (newBadges.isNotEmpty) {
                        for (final badge in newBadges) {
                          if (mounted) {
                            _showBadgeUnlockPopup(badge);
                          }
                        }
                      }
                    },
                    onUnmark: () async {
                      final habitService = Provider.of<HabitService>(context, listen: false);
                      final authService = Provider.of<AuthService>(context, listen: false);
                      await habitService.unmarkHabitAsCompleted(habit.id, user: authService.currentUser, authService: authService);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Habit "${habit.name}" unmarked for today.'), backgroundColor: Colors.orange),
                        );
                      }
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showAddHabitBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: const HabitSelectionForm(),
        );
      },
    );
  }

  Widget _buildQuickAccessCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.1),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBadgeUnlockPopup(BadgeModel badge) {
    // Show overlay popup at the top of the screen
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;
    
    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: BadgeUnlockPopup(
          badge: badge,
          onDismiss: () {
            overlayEntry.remove();
          },
        ),
      ),
    );
    
    overlay.insert(overlayEntry);
    
    // Auto-dismiss after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  void _showBadgeEarnedDialog(BuildContext context, String badge) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Badge Earned!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events,
              size: 64,
              color: Colors.amber,
            ),
            const SizedBox(height: 16),
            Text(
              badge,
              style: Theme.of(context).textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Keep up the good work!',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>?> _showEnvironmentalMetricsDialog(BuildContext context) async {
    final co2Controller = TextEditingController();
    final waterController = TextEditingController();
    final plasticController = TextEditingController();
    return await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Environmental Impact Metrics'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: co2Controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'CO₂ Saved (kg)',
              ),
            ),
            TextField(
              controller: waterController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Water Saved (liters)',
              ),
            ),
            TextField(
              controller: plasticController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Plastic Reduced (items)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop({
                'co2': double.tryParse(co2Controller.text) ?? 0.0,
                'water': double.tryParse(waterController.text) ?? 0.0,
                'plastic': int.tryParse(plasticController.text) ?? 0,
              });
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String _getTabTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'DailyFuel';
      case 1:
        return 'Challenges';
      case 2:
        return 'Rewards';
      case 3:
        return 'Learn';
      case 4:
        return 'Insights';
      default:
        return 'DailyFuel';
    }
  }

  String _getTabInfoText(int index) {
    switch (index) {
      case 0:
        return 'This is your home page for tracking and managing your daily habits. Add new habits, mark them as completed, and earn points for consistency. Personalized recommendations help you build sustainable routines.';
      case 1:
        return 'Browse and join habit challenges! Track your progress, compete with others, and earn extra rewards for completing challenges.';
      case 2:
        return 'View your points, badges, and redeem exciting rewards in the store. Earn points by earning badges and view them in the recent Activity.';
      case 3:
        return 'Access educational content to learn more about healthy and sustainable habits. Rate articles and expand your knowledge.';
      case 4:
        return 'See insights and statistics about your habit journey. Track your progress, streaks, and discover your environmental impact recorded by you.';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getTabTitle()),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About this page',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('About ${_getTabTitle()}'),
                  content: Text(_getTabInfoText(_selectedIndex)),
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
          IconButton(
            icon: const Icon(Icons.event),
            tooltip: 'Events',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EventsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
          Consumer<ThemeService>(
            builder: (context, themeService, child) {
              return IconButton(
                icon: Icon(
                  themeService.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: () {
                  themeService.toggleTheme();
                },
                tooltip: 'Toggle Theme',
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavItemTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Challenges',
          ),
          NavigationDestination(
            icon: Icon(Icons.stars_outlined),
            selectedIcon: Icon(Icons.stars),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {
                _showAddHabitBottomSheet(context);
              },
              child: const Icon(Icons.add),
            )
          : _selectedIndex == 3
              ? FloatingActionButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EducationalContentRatingScreen(),
                      ),
                    );
                  },
                  child: const Icon(Icons.rate_review),
                )
              : null,
    );
  }
}

class HabitSelectionForm extends StatefulWidget {
  const HabitSelectionForm({Key? key}) : super(key: key);

  @override
  State<HabitSelectionForm> createState() => _HabitSelectionFormState();
}

class _HabitSelectionFormState extends State<HabitSelectionForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'Environmental';
  final List<String> _categories = ['Environmental', 'Health', 'Social', 'Custom'];
  bool _showCustomForm = false;
  String _searchQuery = '';
  
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final habitService = Provider.of<HabitService>(context);
    final authService = Provider.of<AuthService>(context);
    final predefinedHabits = PredefinedHabits.getAllHabits(authService.currentUser!.id)
      .where((habit) =>
        habit.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        habit.description.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title
          Text(
            'Add New Habit',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          // Search bar for predefined habits
          TextField(
            decoration: const InputDecoration(
              labelText: 'Search predefined habits',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 12),
          if (predefinedHabits.isNotEmpty) ...[
            Text('Choose a predefined habit:', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: predefinedHabits.length,
              itemBuilder: (context, index) {
                final habit = predefinedHabits[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: Icon(_getCategoryIcon(habit.category), color: _getCategoryColor(habit.category)),
                    title: Text(habit.name),
                    subtitle: Text(habit.description),
                    trailing: ElevatedButton(
                      onPressed: () async {
                        await _addPredefinedHabit(habit, habitService);
                      },
                      child: const Text('Add'),
                    ),
                  ),
                );
              },
            ),
            const Divider(height: 32),
          ],
          // Custom habit form
          Text('Or create a custom habit below:',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Habit Name'),
                  validator: (value) => value == null || value.isEmpty ? 'Please enter a name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (value) => value == null || value.isEmpty ? 'Please enter a description' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  items: _categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val ?? _selectedCategory),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final newHabit = HabitModel(
                        id: '',
                        name: _nameController.text.trim(),
                        description: _descriptionController.text.trim(),
                        category: _selectedCategory,
                        pointsPerCompletion: 10,
                        userId: authService.currentUser!.id,
                        createdAt: DateTime.now(),
                        iconName: 'stars',
                        isCustom: true,
                        completedDates: [],
                        streakCount: 0,
                        progress: const {},
                        tags: [],
                        difficulty: 2.0,
                        estimatedTimeMinutes: 15,
                        isPositive: true,
                        environmentalMetrics: const {},
                      );
                      final alreadyExists = habitService.habits.any((h) => h.name.toLowerCase() == newHabit.name.toLowerCase() && h.category == newHabit.category);
                      if (alreadyExists) {
                        if (!mounted) return;
                        Navigator.pop(context);
                        Future.delayed(const Duration(milliseconds: 100), () {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('You already have this habit!'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        });
                        return;
                      }
                      await habitService.addHabit(newHabit);
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      Future.delayed(const Duration(milliseconds: 100), () {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${newHabit.name} added successfully!'), backgroundColor: Colors.green),
                          );
                        }
                      });
                    }
                  },
                  child: const Text('Add Habit'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPredefinedHabit(HabitModel habit, HabitService habitService) async {
    final alreadyExists = habitService.habits.any((h) => h.name.toLowerCase() == habit.name.toLowerCase() && h.category == habit.category);
    if (alreadyExists) {
      if (!mounted) return;
      Navigator.pop(context);
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('You already have this habit!'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      });
      return;
    }
    await habitService.addHabit(habit);
    if (habitService.error != null && habitService.error!.isNotEmpty) {
      if (!mounted) return;
      Navigator.pop(context);
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(habitService.error!),
              backgroundColor: Colors.orange,
            ),
          );
        }
      });
      habitService.clearError();
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    // Show success message
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${habit.name} added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    });
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.red;
      case 'social':
        return Colors.blue;
      case 'custom':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Icons.eco;
      case 'health':
        return Icons.favorite;
      case 'social':
        return Icons.people;
      case 'custom':
        return Icons.stars;
      default:
        return Icons.stars;
    }
  }
}