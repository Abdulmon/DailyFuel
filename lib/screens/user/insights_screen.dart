import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/event_service.dart';
import 'package:dailyfuel_fyp/services/educational_content_service.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:dailyfuel_fyp/models/user_model.dart';
import 'package:dailyfuel_fyp/screens/user/educational_content_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({Key? key}) : super(key: key);

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _isLoading = false;
  Map<String, dynamic> _insights = {};
  late EducationalContentService _contentService;

  @override
  void initState() {
    super.initState();
    _generateInsights();
    // Listen for changes in educational content to update progress
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _contentService = Provider.of<EducationalContentService>(context, listen: false);
      _contentService.addListener(_onContentChanged);
    });
  }

  @override
  void dispose() {
    _contentService.removeListener(_onContentChanged);
    super.dispose();
  }

  void _onContentChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _generateInsights() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final habitService = Provider.of<HabitService>(context, listen: false);
      final challengeService = Provider.of<ChallengeService>(context, listen: false);
      final eventService = Provider.of<EventService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      
      // Load additional data
      await challengeService.loadUserChallenges(authService.currentUser!.id);
      await eventService.loadEvents();
      
      final insights = habitService.generateInsights();
      
      if (!mounted) return;
      setState(() {
        _insights = insights;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser!;
    final habitService = Provider.of<HabitService>(context);
    final challengeService = Provider.of<ChallengeService>(context);
    final eventService = Provider.of<EventService>(context);
    final contentService = Provider.of<EducationalContentService>(context);
    final habits = habitService.habits;
    final environmentalHabits = habits.where((h) => h.category == 'Environmental').toList();
    final userChallenges = challengeService.userChallenges;
    final joinedEvents = eventService.getEventsJoinedByUser(user.id);
    final allContent = contentService.content;
    final articlesRead = contentService.articlesRead;
    // Only count as read if the article still exists
    final readCount = allContent.where((c) => articlesRead.contains(c.id)).length;
    final totalArticles = allContent.length;
    final categoriesExplored = allContent
      .where((c) => articlesRead.contains(c.id))
      .map((c) => c.category)
      .where((cat) => cat.isNotEmpty)
      .toSet();
    final recommended = allContent.where((c) => !articlesRead.contains(c.id)).toList();
    final recommendedArticle = recommended.isNotEmpty ? recommended.first : null;
    
    final isContentLoading = allContent.isEmpty && contentService.isLoading;
    return Scaffold(
      body: (_isLoading || isContentLoading)
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _generateInsights,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Environmental Impact Summary
                    _buildEnvironmentalImpactCard(environmentalHabits, user),
                    const SizedBox(height: 24),
                    
                    // Community Engagement
                    _buildCommunityEngagementCard(userChallenges, joinedEvents, user),
                    const SizedBox(height: 24),
                    
                    // Personal Progress
                    _buildPersonalProgressCard(habits, user),
                    const SizedBox(height: 24),
                    
                    // Environmental Impact Details
                    _buildEnvironmentalDetailsCard(environmentalHabits),
                    const SizedBox(height: 24),
                    
                    // Habit Consistency
                    _buildHabitConsistencyCard(habits),
                    const SizedBox(height: 24),
                    
                    // Category Distribution
                    _buildCategoryDistributionCard(habits),
                    const SizedBox(height: 32),
                    _buildLearningProgressCard(readCount, totalArticles, categoriesExplored.length, recommendedArticle),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEnvironmentalImpactCard(List<HabitModel> environmentalHabits, UserModel user) {
    double totalCo2Saved = 0;
    int totalEnvironmentalCompletions = 0;
    for (final habit in environmentalHabits) {
      totalEnvironmentalCompletions += habit.completedDates.length;
      if (habit.environmentalMetrics.isNotEmpty) {
        habit.environmentalMetrics.forEach((date, metrics) {
          totalCo2Saved += (metrics['co2'] ?? 0.0) as double;
        });
      } else {
        totalCo2Saved += habit.completedDates.length * 2.5;
      }
    }
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.green.shade400, Colors.green.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.eco, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Environmental Impact',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${user.points} impact points earned',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildImpactStat(
                    'Environmental Habits',
                    '${environmentalHabits.length}',
                    Icons.eco,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildImpactStat(
                    'Completions',
                    '$totalEnvironmentalCompletions',
                    Icons.check_circle,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildImpactStat(
                    'CO₂ Saved',
                    '${totalCo2Saved.toStringAsFixed(1)}kg',
                    Icons.cloud,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityEngagementCard(List<dynamic> userChallenges, List<dynamic> joinedEvents, UserModel user) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.people, color: Theme.of(context).colorScheme.primary, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Community Engagement',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Challenges Joined',
                    '${userChallenges.length}',
                    Icons.emoji_events,
                    Colors.amber,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Events Attended',
                    '${joinedEvents.length}',
                    Icons.event,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FutureBuilder<int>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.id)
                        .collection('unlocked_badges')
                        .get()
                        .then((snapshot) => snapshot.size),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return _buildStatCard('Badges Earned', '...', Icons.stars, Colors.purple);
                      }
                      return _buildStatCard('Badges Earned', '${snapshot.data}', Icons.stars, Colors.purple);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalProgressCard(List<HabitModel> habits, UserModel user) {
    final totalCompletions = habits.fold<int>(0, (sum, habit) => sum + habit.completedDates.length);
    final currentStreak = habits.fold<int>(0, (max, habit) => habit.streakCount > max ? habit.streakCount : max);
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, color: Theme.of(context).colorScheme.primary, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Personal Progress',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Habits',
                    '${habits.length}',
                    Icons.list_alt,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Total Completions',
                    '$totalCompletions',
                    Icons.check_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Current Streak',
                    '$currentStreak days',
                    Icons.local_fire_department,
                    Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentalDetailsCard(List<HabitModel> environmentalHabits) {
    if (environmentalHabits.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Environmental Impact Details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.eco_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'No environmental habits yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                    Text(
                      'Add environmental habits to see your impact',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Environmental Impact Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...environmentalHabits.map((habit) => _buildHabitImpactItem(habit)),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitImpactItem(HabitModel habit) {
    double co2Saved = 0;
    double waterSaved = 0;
    if (habit.environmentalMetrics.isNotEmpty) {
      habit.environmentalMetrics.forEach((date, metrics) {
        co2Saved += (metrics['co2'] ?? 0.0) as double;
        waterSaved += (metrics['water'] ?? 0.0) as double;
      });
    } else {
      // fallback to static estimate if no metrics
      co2Saved = habit.completedDates.length * 0.2;
      waterSaved = habit.completedDates.length * 2;
    }
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.green.withOpacity(0.1),
            child: Icon(Icons.eco, color: Colors.green, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                                 Text(
                   '${habit.completedDates.length} completions',
                   style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                 ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${co2Saved.toStringAsFixed(1)}kg CO₂',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
              ),
              Text(
                '${waterSaved.toStringAsFixed(1)}L water',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHabitConsistencyCard(List<HabitModel> habits) {
    if (habits.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Habit Consistency',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.trending_up_outlined, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'No habits to track',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final mostConsistent = habits.reduce((a, b) => a.streakCount > b.streakCount ? a : b);
         final mostCompleted = habits.reduce((a, b) => a.completedDates.length > b.completedDates.length ? a : b);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Consistency',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildConsistencyItem(
              'Most Consistent',
              mostConsistent.name,
              '${mostConsistent.streakCount} day streak',
              Icons.local_fire_department,
              Colors.orange,
            ),
            const SizedBox(height: 12),
                         _buildConsistencyItem(
               'Most Completed',
               mostCompleted.name,
               '${mostCompleted.completedDates.length} times',
               Icons.check_circle,
               Colors.green,
             ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsistencyItem(String title, String habitName, String subtitle, IconData icon, Color color) {
    return Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              Text(
                habitName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildCategoryDistributionCard(List<HabitModel> habits) {
    if (habits.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Habit Categories',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Column(
                  children: [
                                         Icon(Icons.pie_chart, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'No habits to display',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Categories',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: _buildCategoryChart(habits),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImpactStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildCategoryChart(List<HabitModel> habits) {
    final categories = <String, int>{};
    for (final habit in habits) {
      categories[habit.category] = (categories[habit.category] ?? 0) + 1;
    }
    
    final categoryColors = {
      'Environmental': Colors.green,
      'Health': Colors.red,
      'Social': Colors.blue,
      'Custom': Colors.purple,
    };
    
    final sections = <PieChartSectionData>[];
    categories.forEach((category, count) {
      final color = categoryColors[category] ?? Colors.grey;
      sections.add(
        PieChartSectionData(
          title: '$category\n$count',
          value: count.toDouble(),
          color: color,
          radius: 80,
          titleStyle: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    });
    
    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 0,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildLearningProgressCard(int articlesRead, int totalArticles, int categoriesExplored, EducationalContent? recommended) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book, color: Colors.blue, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Learning Progress',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Articles Read',
                    '$articlesRead', // Only show the number, not x/y
                    Icons.article,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard(
                    'Categories Explored',
                    '$categoriesExplored',
                    Icons.category,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (recommended != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recommended for you:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(recommended.title, style: const TextStyle(fontSize: 16)),
                  Text(recommended.description, style: TextStyle(color: Colors.grey.shade600)),
                  const SizedBox(height: 8),
                ],
              ),
            // Removed the Show Results button
          ],
        ),
      ),
    );
  }
}