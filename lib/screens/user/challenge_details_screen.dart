import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/models/challenge_model.dart';
import 'package:dailyfuel_fyp/utils/category_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeDetailsScreen extends StatefulWidget {
  final ChallengeModel challenge;
  final bool isMyChallenge;

  const ChallengeDetailsScreen({
    Key? key,
    required this.challenge,
    required this.isMyChallenge,
  }) : super(key: key);

  @override
  State<ChallengeDetailsScreen> createState() => _ChallengeDetailsScreenState();
}

class _ChallengeDetailsScreenState extends State<ChallengeDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
   
   // Check if user is logged in
   if (currentUserId.isEmpty) {
     return Scaffold(
       appBar: AppBar(
         title: Text(widget.challenge.title),
       ),
       body: const Center(
         child: Column(
           mainAxisAlignment: MainAxisAlignment.center,
           children: [
             Icon(Icons.lock, size: 64, color: Colors.grey),
             SizedBox(height: 16),
             Text(
               'Please log in to view challenge details',
               style: TextStyle(fontSize: 18, color: Colors.grey),
             ),
           ],
         ),
       ),
     );
   }
   
    final userProgress = widget.challenge.leaderboard[currentUserId] ?? 0;
    final progressPercentage = widget.challenge.targetCompletions > 0 
        ? (userProgress / widget.challenge.targetCompletions).clamp(0.0, 1.0) 
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.challenge.title),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Leaderboard'),
            Tab(text: 'Analytics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(progressPercentage, userProgress),
          _buildLeaderboardTab(),
          _buildAnalyticsTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(double progressPercentage, int userProgress) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Challenge header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getCategoryIcon(widget.challenge.category),
                        color: _getCategoryColor(widget.challenge.category),
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.challenge.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.challenge.category,
                              style: TextStyle(
                                color: _getCategoryColor(widget.challenge.category),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getDifficultyColor(widget.challenge.difficulty),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.challenge.difficulty.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.challenge.description,
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Progress section (only for joined challenges)
          if (widget.isMyChallenge) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.trending_up, color: Colors.blue),
                        const SizedBox(width: 8),
                        const Text(
                          'Your Progress',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${widget.challenge.pointsReward} pts',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progressPercentage,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getDifficultyColor(widget.challenge.difficulty),
                      ),
                      minHeight: 8,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$userProgress / ${widget.challenge.targetCompletions} completed',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.challenge.daysRemaining} days remaining',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Challenge stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Challenge Stats',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatItem(
                          'Participants',
                          '${widget.challenge.participants.length}',
                          Icons.people,
                        ),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          'Days Left',
                          '${widget.challenge.daysRemaining}',
                          Icons.schedule,
                        ),
                      ),
                      Expanded(
                        child: _buildStatItem(
                          'Reward',
                          '${widget.challenge.pointsReward} pts',
                          Icons.stars,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Challenge dates
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Challenge Period',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatDate(widget.challenge.startDate)} - ${_formatDate(widget.challenge.endDate)}',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardTab() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    
    // Get fresh leaderboard data from service
    final leaderboardData = challengeService.getLeaderboard(widget.challenge.id);
    final challenge = leaderboardData['challenge'] as ChallengeModel?;
    final leaderboardEntries = leaderboardData['leaderboard'] as List<MapEntry<String, int>>;
    
    // Create a complete list of all participants with their progress
    final allParticipants = challenge?.participants ?? widget.challenge.participants;
    final leaderboardMap = Map<String, int>.fromEntries(leaderboardEntries);
    
    // Add participants with 0 progress if they're not in leaderboard
    for (final participantId in allParticipants) {
      if (!leaderboardMap.containsKey(participantId)) {
        leaderboardMap[participantId] = 0;
      }
    }
    
    // Sort by progress (descending) then by completion date (ascending)
    final displayEntries = leaderboardMap.entries.toList()
      ..sort((a, b) {
        final progressA = a.value;
        final progressB = b.value;
        
        // First sort by progress (descending)
        if (progressA != progressB) {
          return progressB.compareTo(progressA);
        }
        
        // If progress is equal, sort by completion date (earlier first)
        final completionDateA = challenge?.completionDates[a.key];
        final completionDateB = challenge?.completionDates[b.key];
        
        if (completionDateA != null && completionDateB != null) {
          return completionDateA.compareTo(completionDateB);
        } else if (completionDateA != null) {
          return -1; // A completed, B not
        } else if (completionDateB != null) {
          return 1; // B completed, A not
        }
        
        return 0;
      });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Colors.amber),
                      const SizedBox(width: 8),
                      const Text(
                        'Leaderboard',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${challenge?.participants.length ?? widget.challenge.participants.length} participants',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (displayEntries.isNotEmpty) ...[
                    ...displayEntries.asMap().entries.map((entry) {
                      final index = entry.key;
                      final leaderboardEntry = entry.value;
                      final isCurrentUser = leaderboardEntry.key == currentUserId;
                      
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isCurrentUser ? Colors.blue.withOpacity(0.1) : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isCurrentUser ? Border.all(color: Colors.blue, width: 2) : null,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: index < 3 ? _getMedalColor(index) : Colors.grey[300],
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: index < 3 
                                  ? Icon(Icons.emoji_events, color: Colors.white, size: 20)
                                  : Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FutureBuilder<String>(
                                    future: _getUserName(leaderboardEntry.key),
                                    builder: (context, snapshot) {
                                      final userName = snapshot.data ?? 'Unknown User';
                                      return Text(
                                        isCurrentUser ? 'You' : userName,
                                        style: TextStyle(
                                          fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w500,
                                          fontSize: 16,
                                          color: isCurrentUser ? Colors.blue : null,
                                        ),
                                      );
                                    },
                                  ),
                                  Text(
                                    '${leaderboardEntry.value} / ${challenge?.targetCompletions ?? widget.challenge.targetCompletions} completions',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (challenge?.completionDates[leaderboardEntry.key] != null)
                                    Text(
                                      'Completed: ${_formatDate(challenge!.completionDates[leaderboardEntry.key]!)}',
                                      style: TextStyle(
                                        color: Colors.green[600],
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${leaderboardEntry.value} pts',
                              style: TextStyle(
                                fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.w500,
                                fontSize: 16,
                                color: isCurrentUser ? Colors.blue : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ] else ...[
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(Icons.emoji_events_outlined, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No participants yet',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Be the first to compete this challenge!',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentUserId = authService.currentUser?.id ?? '';
    final userProgress = widget.challenge.leaderboard[currentUserId] ?? 0;
    final totalParticipants = widget.challenge.participants.length;
    final averageProgress = (totalParticipants > 0 && widget.challenge.leaderboard.isNotEmpty)
        ? widget.challenge.leaderboard.values.reduce((a, b) => a + b) / totalParticipants 
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Personal Analytics
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Performance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildAnalyticsRow('Your Progress', '$userProgress / ${widget.challenge.targetCompletions}'),
                  _buildAnalyticsRow('Completion Rate', '${((userProgress / widget.challenge.targetCompletions) * 100).toStringAsFixed(1)}%'),
                  _buildAnalyticsRow('Points Earned', '${userProgress * 10} pts'),
                  _buildAnalyticsRow('Potential Reward', '${widget.challenge.pointsReward} pts'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Challenge Analytics
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Challenge Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildAnalyticsRow('Total Participants', '$totalParticipants'),
                  _buildAnalyticsRow('Average Progress', '${averageProgress.toStringAsFixed(1)} completions'),
                  _buildAnalyticsRow('Days Remaining', '${widget.challenge.daysRemaining}'),
                  _buildAnalyticsRow('Challenge Status', widget.challenge.isOngoing ? 'Active' : 'Completed'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Colors.grey[600]),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAnalyticsRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getMedalColor(int position) {
    switch (position) {
      case 0:
        return Colors.amber; // Gold
      case 1:
        return Colors.grey[400]!; // Silver
      case 2:
        return Colors.brown[300]!; // Bronze
      default:
        return Colors.grey[300]!;
    }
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

  Color _getCategoryColor(String category) {
    return CategoryUtils.getChallengeCategoryColor(category);
  }

  IconData _getCategoryIcon(String category) {
    return CategoryUtils.getChallengeCategoryIcon(category);
  }

  Future<String> _getUserName(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return userDoc.data()?['name'] ?? 'Unknown User';
      }
      return 'Unknown User';
    } catch (e) {
      return 'Unknown User';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
} 