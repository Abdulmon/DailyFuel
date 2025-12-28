import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';

class HabitCard extends StatelessWidget {
  final HabitModel habit;
  final VoidCallback onTap;
  final VoidCallback onComplete;
  final VoidCallback? onUnmark;

  const HabitCard({
    Key? key,
    required this.habit,
    required this.onTap,
    required this.onComplete,
    this.onUnmark,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isCompleted = habit.isCompletedToday();
    final iconData = _getIconData(habit.iconName);
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final isPartOfChallenge = challengeService.userChallenges.any((challenge) => 
      challenge.habitIds.contains(habit.id) && challenge.isOngoing
    );
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isCompleted
            ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon and category indicator
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _getCategoryColor(habit.category).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  iconData,
                  color: _getCategoryColor(habit.category),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              
              // Habit details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            habit.name,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (isPartOfChallenge)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.emoji_events,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 2),
                                const Text(
                                  'Challenge',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      habit.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.stream_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Streak: ${habit.streakCount} days',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.emoji_events_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${habit.pointsPerCompletion} pts',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              
              // Toggle complete/unmark button
              isCompleted
                  ? IconButton(
                      onPressed: onUnmark,
                      icon: const Icon(Icons.undo),
                      color: Colors.red,
                      iconSize: 32,
                      tooltip: 'Unmark as done',
                    )
                  : IconButton(
                      onPressed: onComplete,
                      icon: const Icon(Icons.circle_outlined),
                      color: Theme.of(context).colorScheme.primary,
                      iconSize: 32,
                      tooltip: 'Mark as done',
                    ),
            ],
          ),
        ),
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

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Environmental':
        return Colors.green;
      case 'Health':
        return Colors.red;
      case 'Social':
        return Colors.blue;
      case 'Custom':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }
}