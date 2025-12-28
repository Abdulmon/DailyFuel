import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class HabitDetailsScreen extends StatefulWidget {
  final HabitModel habit;

  const HabitDetailsScreen({
    Key? key,
    required this.habit,
  }) : super(key: key);

  @override
  State<HabitDetailsScreen> createState() => _HabitDetailsScreenState();
}

class _HabitDetailsScreenState extends State<HabitDetailsScreen> {
  HabitModel? _habit;

  @override
  void initState() {
    super.initState();
    _habit = widget.habit;
  }

  Future<void> _markHabitAsCompleted() async {
    final habitService = Provider.of<HabitService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    final pointsAwarded = await habitService.markHabitAsCompleted(
      _habit!.id, 
      authService.currentUser!,
      authService: authService,
    );
    
    // Update with the latest habit data
    final index = habitService.habits.indexWhere((h) => h.id == _habit!.id);
    if (index != -1) {
      setState(() {
        _habit = habitService.habits[index];
      });
    }
    
    // Add points to user if not already completed today
  }

  @override
  Widget build(BuildContext context) {
    if (_habit == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    final isCompletedToday = _habit!.isCompletedToday();
    final createdAgo = DateTime.now().difference(_habit!.createdAt);
    final isFirst24h = createdAgo.inHours < 24;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_habit!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              _showDeleteConfirmationDialog(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isFirst24h)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  border: Border.all(color: Colors.orange),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Points will not be awarded for completions within the first 24 hours of creating this habit.',
                        style: TextStyle(color: Colors.orange[900]),
                      ),
                    ),
                  ],
                ),
              ),
            // Habit header
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Icon(
                    _getIconData(_habit!.iconName),
                    size: 36,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _habit!.name,
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _habit!.category,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Description
            Text(
              'Description',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _habit!.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (_habit!.tips.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  border: Border.all(color: Colors.blue),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _habit!.tips[(DateTime.now().millisecondsSinceEpoch ~/ 1000) % _habit!.tips.length],
                        style: TextStyle(color: Colors.blue[900]),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            
            // Statistics
            Text(
              'Statistics',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard(
                  context,
                  'Streak',
                  '${_habit!.streakCount} days',
                  Icons.local_fire_department,
                  Colors.orange,
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  context,
                  'This Month',
                  '${_habit!.getCompletionsInCurrentMonth()} times',
                  Icons.calendar_month,
                  Colors.blue,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard(
                  context,
                  'Points Earned',
                  '${_habit!.completedDates.where((date) => date.isAfter(_habit!.createdAt.add(const Duration(hours: 24)))).length * _habit!.pointsPerCompletion}',
                  Icons.emoji_events,
                  Colors.amber,
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  context,
                  'Consistency',
                  '${(_habit!.getConsistencyRate() * 100).toStringAsFixed(0)}%',
                  Icons.trending_up,
                  Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Progress chart
            Text(
              'Monthly Progress',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: _buildProgressChart(),
            ),
            const SizedBox(height: 24),
            
            // Completion history
            Text(
              'Recent Completions',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (_habit!.completedDates.isEmpty)
              const Text('No completions recorded yet.'),
            if (_habit!.completedDates.isNotEmpty)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _habit!.completedDates.length > 5 ? 5 : _habit!.completedDates.length,
                itemBuilder: (context, index) {
                  final sortedDates = List<DateTime>.from(_habit!.completedDates)
                    ..sort((a, b) => b.compareTo(a));
                  final date = sortedDates[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      child: Icon(
                        Icons.check,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: Text('Completed'),
                    subtitle: Text(DateFormat('EEEE, MMMM d, y').format(date)),
                    trailing: Text(DateFormat('h:mm a').format(date)),
                  );
                },
              ),
          ],
        ),
      ),
      // Removed Mark as Completed button
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(
                icon,
                color: color,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressChart() {
    final days = DateTime.now().day;
    final completedDays = _habit!.completedDates
        .where((date) => 
            date.month == DateTime.now().month && 
            date.year == DateTime.now().year)
        .map((date) => date.day)
        .toSet();
    
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceEvenly,
        maxY: 1,
        minY: 0,
        barGroups: List.generate(days, (index) {
          final day = index + 1;
          return BarChartGroupData(
            x: day,
            barRods: [
              BarChartRodData(
                toY: completedDays.contains(day) ? 1 : 0,
                color: completedDays.contains(day) 
                    ? Theme.of(context).colorScheme.primary 
                    : Colors.grey[300],
                width: 16,
                borderRadius: BorderRadius.zero,
              ),
            ],
          );
        }),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                // Show every 5th day
                if (value % 5 == 0 || value == 1) {
                  return Text(
                    value.toInt().toString(),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ),
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
      ),
    );
  }
  
  void _showDeleteConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Habit'),
      content: const Text(
          'Are you sure you want to delete this habit? This action cannot be undone and if deleted before a 7-day Streak, it will result in a 50% point reduction from the already accumulated points.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
            Navigator.of(context).pop(); // dismiss dialog first

            // ⚠️ capture NavigatorState and ScaffoldMessengerState early
            final navigator = Navigator.of(context, rootNavigator: true);
            final scaffoldMessenger = ScaffoldMessenger.of(context);
              
            final habitService =
                Provider.of<HabitService>(context, listen: false);
            final authService =
                Provider.of<AuthService>(context, listen: false);

            if (_habit!.streakCount < 7) {
              // Only completions after the first one award points
              final awardedCompletions = (_habit!.completedDates.length - 1).clamp(0, _habit!.completedDates.length);
              final awardedPoints = _habit!.pointsPerCompletion * awardedCompletions;
              if (awardedPoints > 0) {
                final deduction = (awardedPoints * 0.5).round();
                if (deduction > 0) {
                  authService.addPoints(-deduction,
                      reason: 'Habit deleted before 7-day streak');
                }
              }
            }
              
            await habitService.deleteHabit(
                _habit!.id, authService.currentUser!.id);

            // now we use the previously captured navigator
            navigator.popUntil((route) => route.isFirst);

            scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text('Habit deleted successfully'),
                  backgroundColor: Colors.green,
                ),
              );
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
  
  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'eco':
        return Icons.eco;
      case 'water_drop':
        return Icons.water_drop;
      case 'lightbulb':
        return Icons.lightbulb_outline;
      case 'local_dining':
        return Icons.local_dining;
      case 'directions_bus':
        return Icons.directions_bus;
      case 'favorite':
        return Icons.favorite;
      case 'people':
        return Icons.people;
      case 'stars':
        return Icons.stars;
      case 'recycle':
        return Icons.recycling;
      default:
        return Icons.eco;
    }
  }
}