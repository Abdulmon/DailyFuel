import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/models/challenge_model.dart';
import 'package:dailyfuel_fyp/utils/category_utils.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:dailyfuel_fyp/screens/user/challenge_details_screen.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({Key? key}) : super(key: key);

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadChallenges();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadChallenges() async {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    try {
      await challengeService.loadAllChallenges();
      if (authService.isAuthenticated) {
        await challengeService.loadUserChallenges(authService.currentUser!.id);
      }
    } catch (e) {
      print('Error loading challenges: $e');
    }
    
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final challengeService = Provider.of<ChallengeService>(context);
    final String? errorMsg = challengeService.error;
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMsg != null && errorMsg.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          errorMsg,
                          style: const TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadChallenges,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Custom TabBar without AppBar
                    Container(
                      color: Theme.of(context).colorScheme.surface,
                      child: TabBar(
                        controller: _tabController,
                        tabs: const [
                          Tab(text: 'Available'),
                          Tab(text: 'My Challenges'),
                          Tab(text: 'Completed'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildAvailableChallenges(),
                          _buildMyChallenges(),
                          _buildCompletedChallenges(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildAvailableChallenges() {
    return Consumer<ChallengeService>(
      builder: (context, challengeService, child) {
        final authService = Provider.of<AuthService>(context, listen: false);
        final currentUserId = authService.currentUser!.id;
        final availableChallenges = challengeService.challenges
            .where((challenge) => 
                challenge.isActive && 
                !challenge.participants.contains(currentUserId))
            .toList();

        if (availableChallenges.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No available challenges',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Check back later for new challenges!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadChallenges,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: availableChallenges.length,
            itemBuilder: (context, index) {
              return _buildChallengeCard(availableChallenges[index], false);
            },
          ),
        );
      },
    );
  }

  Widget _buildMyChallenges() {
    return Consumer<ChallengeService>(
      builder: (context, challengeService, child) {
        final authService = Provider.of<AuthService>(context, listen: false);
        final currentUserId = authService.currentUser!.id;
        final myChallenges = challengeService.userChallenges
            .where((challenge) =>
                challenge.participants.contains(currentUserId) &&
                challenge.isActive &&
                DateTime.now().isAfter(challenge.startDate) &&
                DateTime.now().isBefore(challenge.endDate) &&
                !challenge.completionDates.containsKey(currentUserId))
            .toList();

        if (myChallenges.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'You haven\'t joined any challenges yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Join a challenge to start earning points!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadChallenges,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myChallenges.length,
            itemBuilder: (context, index) {
              return _buildChallengeCard(myChallenges[index], true);
            },
          ),
        );
      },
    );
  }

  Widget _buildCompletedChallenges() {
    return Consumer<ChallengeService>(
      builder: (context, challengeService, child) {
        final authService = Provider.of<AuthService>(context, listen: false);
        final currentUserId = authService.currentUser!.id;
        final completedChallenges = challengeService.userChallenges
            .where((challenge) =>
                challenge.completionDates.containsKey(currentUserId) ||
                challenge.endDate.isBefore(DateTime.now()))
            .toList();

        if (completedChallenges.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No completed challenges yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Complete challenges to see them here!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadChallenges,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: completedChallenges.length,
            itemBuilder: (context, index) {
              return _buildChallengeCard(completedChallenges[index], true);
            },
          ),
        );
      },
    );
  }

  Widget _buildChallengeCard(ChallengeModel challenge, bool isMyChallenge) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final habitService = Provider.of<HabitService>(context, listen: false);
    final currentUserId = authService.currentUser!.id;
    final leaderboardEntries = challenge.leaderboard.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final userProgress = challenge.leaderboard[currentUserId] ?? 0;
    final progressPercentage = challenge.targetCompletions > 0 
        ? (userProgress / challenge.targetCompletions).clamp(0.0, 1.0) 
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showChallengeDetails(challenge),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Challenge header with status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      challenge.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getDifficultyColor(challenge.difficulty),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      challenge.difficulty.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                challenge.description,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              
              // Progress information
              if (isMyChallenge) ...[
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Progress',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: progressPercentage,
                            backgroundColor: Colors.grey[300],
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _getDifficultyColor(challenge.difficulty),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$userProgress / ${challenge.targetCompletions} completed',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${challenge.pointsReward}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        Text(
                          'points',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              
              // Challenge stats
              Row(
                children: [
                  _buildStatItem(
                    'Participants',
                    '${challenge.participants.length}',
                    Icons.people,
                  ),
                  const SizedBox(width: 24),
                  _buildStatItem(
                    'Days Left',
                    '${challenge.daysRemaining}',
                    Icons.schedule,
                  ),
                  const SizedBox(width: 24),
                  _buildStatItem(
                    'Category',
                    challenge.category,
                    Icons.category,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Show participant count instead of full leaderboard
              Row(
                children: [
                  const Icon(Icons.emoji_events, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${challenge.participants.length} participants',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  if (isMyChallenge)
                    Text(
                      'Your rank: ${_getUserRank(challenge, currentUserId)}',
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Action buttons
              Row(
                children: [
                  if (!isMyChallenge && !challenge.completionDates.containsKey(currentUserId))
                    Expanded(
                      child:
                      ElevatedButton.icon(
                        onPressed: () async {
                          await _joinChallenge(challenge);
                        },
                        icon: const Icon(Icons.emoji_events),
                        label: const Text('Accept Challenge'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _getDifficultyColor(challenge.difficulty),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                      ),
                    ),
                  if (isMyChallenge && !challenge.completionDates.containsKey(currentUserId) && challenge.isActive && DateTime.now().isAfter(challenge.startDate) && DateTime.now().isBefore(challenge.endDate))
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await _leaveChallenge(challenge);
                        },
                        icon: const Icon(Icons.exit_to_app),
                        label: const Text('Leave Challenge'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _joinChallenge(ChallengeModel challenge) async {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final habitService = Provider.of<HabitService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    
    if (currentUserId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in to join challenges'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    
    try {
      await challengeService.joinChallenge(challenge.id, currentUserId);
      
      // Create a unique challenge habit (the challenge itself is the habit)
      int habitsAdded = 0;
      print('Challenge ID: ${challenge.id}');
      print('Current user habits count: ${habitService.habits.length}');
      
      // Clean up any existing duplicate challenge habits first
      final existingChallengeHabits = habitService.habits.where((h) => 
        h.tags.contains(challenge.id) || h.id.startsWith('challenge_${challenge.id}')
      ).toList();
      
      if (existingChallengeHabits.isNotEmpty) {
        print('Found ${existingChallengeHabits.length} existing challenge habits, removing duplicates');
        for (final habit in existingChallengeHabits) {
          await habitService.deleteHabit(habit.id, currentUserId);
          print('Removed duplicate habit: ${habit.id}');
        }
      }
      
      // Check if user already has this challenge habit
      final challengeHabitId = 'challenge_${challenge.id}';
      print('Creating challenge habit with ID: $challengeHabitId');
      print('Current habits: ${habitService.habits.map((h) => h.id).toList()}');
      
      // Check both by ID and by tags to prevent duplicates
      final alreadyHasById = habitService.habits.any((h) => h.id == challengeHabitId);
      final alreadyHasByTag = habitService.habits.any((h) => h.tags.contains(challenge.id));
      
      print('Already has habit by ID: $alreadyHasById');
      print('Already has habit by tag: $alreadyHasByTag');
      
      if (!alreadyHasById && !alreadyHasByTag) {
        // Create a unique challenge habit
        final habitTemplate = HabitModel(
          id: challengeHabitId,
          name: challenge.title,
          description: 'Complete this challenge ${challenge.targetCompletions} times within ${challenge.daysRemaining} days. Earn ${challenge.pointsReward} points when you complete the challenge!',
          category: challenge.category,
          pointsPerCompletion: 0, // No daily points - only awarded on challenge completion
          userId: currentUserId,
          createdAt: DateTime.now(),
          iconName: 'emoji_events', // Challenge icon
          tags: [challenge.category.toLowerCase(), 'challenge', challenge.id],
          difficulty: _getDifficultyFromString(challenge.difficulty),
          estimatedTimeMinutes: 20,
          isPositive: true,
        );
        
        await habitService.addHabit(habitTemplate);
        habitsAdded++;
        print('Added new challenge habit: $challengeHabitId');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Challenge "${challenge.title}" added to your habits!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        print('Challenge habit already exists, skipping creation');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('You are already participating in "${challenge.title}"!'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
      
      // Refresh habit service to update the home screen
      await habitService.initializeHabits(currentUserId);
      
      // Refresh challenge service to update leaderboard data
      await challengeService.loadAllChallenges();
      await challengeService.loadUserChallenges(currentUserId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully joined ${challenge.title}!${habitsAdded > 0 ? ' $habitsAdded challenge habit(s) added to your list.' : ''}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        // Refresh challenges to update the UI
        await _loadChallenges();
        
        // Force refresh the home screen to show new habits
        if (Navigator.canPop(context)) {
          Navigator.pop(context); // Go back to home screen
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to join challenge: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatHabitName(String habitId) {
    // Convert habit ID to a readable name
    return habitId
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : '')
        .join(' ');
  }

  double _getDifficultyFromString(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return 1.5;
      case 'medium':
        return 2.5;
      case 'hard':
        return 4.0;
      default:
        return 2.0;
    }
  }

  Future<void> _leaveChallenge(ChallengeModel challenge) async {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final habitService = Provider.of<HabitService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    
    if (currentUserId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in to leave challenges'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    
    try {
      await challengeService.leaveChallenge(challenge.id, currentUserId);
      
      // Remove challenge habit from user's habits
      final challengeHabitId = 'challenge_${challenge.id}';
      print('Looking for challenge habit: $challengeHabitId');
      print('Current habits: ${habitService.habits.map((h) => h.id).toList()}');
      
      final habit = habitService.habits.where((h) => h.id == challengeHabitId).toList();
      if (habit.isNotEmpty) {
        print('Found habit to delete: ${habit.first.id}');
        await habitService.deleteHabit(habit.first.id, currentUserId);
        print('Removed challenge habit: $challengeHabitId');
      } else {
        print('No habit found with ID: $challengeHabitId');
      }
      
      // Refresh habit service to update the home screen
      await habitService.initializeHabits(currentUserId);
      print('Refreshed habit service');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You have left ${challenge.title} and associated habits were removed.'),
            backgroundColor: Colors.orange,
          ),
        );
        // Refresh challenges to update the UI
        await _loadChallenges();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to leave challenge: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showChallengeDetails(ChallengeModel challenge) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    final isMyChallenge = challenge.participants.contains(currentUserId);
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ChallengeDetailsScreen(
          challenge: challenge,
          isMyChallenge: isMyChallenge,
        ),
      ),
    );
  }

  int _getUserRank(ChallengeModel challenge, String userId) {
    final leaderboardEntries = challenge.leaderboard.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    for (int i = 0; i < leaderboardEntries.length; i++) {
      if (leaderboardEntries[i].key == userId) {
        return i + 1;
      }
    }
    return leaderboardEntries.length + 1; // User not found in leaderboard
  }

  void _showChallengeAnalytics(ChallengeModel challenge) async {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    final insights = challengeService.generateChallengeInsights(currentUserId);
    final leaderboardData = challengeService.getLeaderboard(challenge.id);
   
   // Check if challenge was found
   if (leaderboardData['challenge'] == null) {
     if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(
           content: Text('Challenge data not found. Please refresh and try again.'),
           backgroundColor: Colors.orange,
         ),
       );
     }
     return;
   }
   
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Analytics: ${challenge.title}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Participants: ${challenge.participants.length}'),
              Text('Progress: ${(challenge.progressPercentage * 100).toStringAsFixed(1)}%'),
              Text('Points Reward: ${challenge.pointsReward}'),
              const SizedBox(height: 12),
              Text('Leaderboard:', style: TextStyle(fontWeight: FontWeight.bold)),
              if ((leaderboardData['leaderboard'] as List).isNotEmpty)
              ...List.generate(
                (leaderboardData['leaderboard'] as List).length,
                (i) {
                  final entry = leaderboardData['leaderboard'][i];
                  return Text('${i + 1}. ${entry.key}: ${entry.value} pts');
                },
              ),
              if ((leaderboardData['leaderboard'] as List).isEmpty)
                const Text('No participants yet', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              Text('Your Insights:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Total Challenges: ${insights['totalChallenges']}'),
              Text('Completed: ${insights['completedChallenges']}'),
              Text('Ongoing: ${insights['ongoingChallenges']}'),
              Text('Total Points Earned: ${insights['totalPointsEarned']}'),
              Text('Favorite Category: ${insights['favoriteCategory'] ?? 'N/A'}'),
              Text('Average Progress: ${(insights['averageProgress'] * 100).toStringAsFixed(1)}%'),
            ],
          ),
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

  Color _getCategoryColor(String category) {
    return CategoryUtils.getChallengeCategoryColor(category);
  }

  IconData _getCategoryIcon(String category) {
    return CategoryUtils.getChallengeCategoryIcon(category);
  }
}