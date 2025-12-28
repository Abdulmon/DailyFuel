import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/models/challenge_model.dart';
import 'package:dailyfuel_fyp/screens/organization/create_challenge_screen.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/utils/theme.dart';

class ChallengeManagementScreen extends StatefulWidget {
  const ChallengeManagementScreen({Key? key}) : super(key: key);

  @override
  State<ChallengeManagementScreen> createState() => _ChallengeManagementScreenState();
}

class _ChallengeManagementScreenState extends State<ChallengeManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isLoadingData = false;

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
    if (_isLoadingData) return; // Prevent multiple simultaneous calls
    
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    _isLoadingData = true;
    setState(() {
      _isLoading = true;
    });
    
    try {
      await challengeService.loadOrganizationChallenges(authService.currentUser!.id);
      // The loadOrganizationChallenges method now automatically updates challenge statuses
    } catch (e) {
      print('Error loading challenges: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      _isLoadingData = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final challengeService = Provider.of<ChallengeService>(context);
    final String? errorMsg = challengeService.error;
    
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.primaryGreenDark
                  : AppTheme.primaryGreenLight,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Back',
                    color: Colors.white,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12),
                    child: Text(
                      'Challenges',
                      style: Theme.of(context).appBarTheme.titleTextStyle,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _showCreateChallengeDialog,
                    icon: const Icon(Icons.add),
                    tooltip: 'Create New Challenge',
                    color: Colors.white,
                  ),
                ],
              ),
            ),
            Container(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.primaryGreenDark
                  : AppTheme.primaryGreenLight,
              child: TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Active'),
                  Tab(text: 'Draft'),
                  Tab(text: 'Completed'),
                ],
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadChallenges,
                child: _isLoading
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
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildActiveChallenges(),
                              _buildDraftChallenges(),
                              _buildCompletedChallenges(),
                            ],
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveChallenges() {
    return Consumer<ChallengeService>(
      builder: (context, challengeService, child) {
                final now = DateTime.now();
        // Temporarily show ALL challenges to debug the filtering issue
        final allChallenges = challengeService.organizationChallenges;
        final activeChallenges = allChallenges
            .where((challenge) => 
                (challenge.isActive || challenge.status == 'active') && 
                challenge.endDate.isAfter(now))
            .toList();
        


        if (activeChallenges.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_circle_outline, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No active challenges',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Create a challenge to get started!',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: activeChallenges.length,
          itemBuilder: (context, index) {
            return _buildChallengeCard(activeChallenges[index], 'active');
          },
        );
      },
    );
  }



  Widget _buildDraftChallenges() {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final draftChallenges = challengeService.organizationChallenges
        .where((challenge) => challenge.status == 'draft')
        .toList();

    if (draftChallenges.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.edit_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No draft challenges',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Create a challenge to see drafts here!',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: draftChallenges.length,
      itemBuilder: (context, index) {
        return _buildChallengeCard(draftChallenges[index], 'draft');
      },
    );
  }

  Widget _buildCompletedChallenges() {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final now = DateTime.now();
    final completedChallenges = challengeService.organizationChallenges
        .where((challenge) => 
            challenge.endDate.isBefore(now)) // Show challenges that have ended
        .toList();

    if (completedChallenges.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No completed challenges',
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

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: completedChallenges.length,
      itemBuilder: (context, index) {
        return _buildChallengeCard(completedChallenges[index], 'completed');
      },
    );
  }

  Widget _buildChallengeCard(ChallengeModel challenge, String status) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            decoration: BoxDecoration(
              color: _getStatusColor(status),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _getStatusIcon(status),
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  status.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (status == 'active')
                  Text(
                    '${challenge.daysRemaining} days left',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),

              ],
            ),
          ),
          
          // Challenge details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _getCategoryIcon(challenge.category),
                      color: _getCategoryColor(challenge.category),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            challenge.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            challenge.category,
                            style: TextStyle(
                              color: _getCategoryColor(challenge.category),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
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
                
                const SizedBox(height: 12),
                
                Text(
                  challenge.description,
                  style: const TextStyle(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 16),
                
                // Stats row
                Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        'Participants',
                        '${challenge.participants.length}',
                        Icons.people,
                      ),
                    ),
                    Expanded(
                      child: _buildStatItem(
                        'Reward',
                        '${challenge.pointsReward} pts',
                        Icons.stars,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Date info
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      '${DateFormat('MMM dd').format(challenge.startDate)} - ${DateFormat('MMM dd').format(challenge.endDate)}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Action buttons
                Row(
                  children: [
                    if (status == 'draft')
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _publishChallenge(challenge),
                          icon: const Icon(Icons.publish),
                          label: const Text('Publish'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    if (status == 'active')
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showChallengeAnalytics(challenge),
                          icon: const Icon(Icons.analytics),
                          label: const Text('Analytics'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _editChallenge(challenge),
                      icon: const Icon(Icons.edit),
                      tooltip: 'Edit Challenge',
                    ),
                    IconButton(
                      onPressed: () => _showChallengeDetails(challenge),
                      icon: const Icon(Icons.info_outline),
                      tooltip: 'Challenge Details',
                    ),
                    if (status != 'completed')
                      IconButton(
                        onPressed: () => _deleteChallenge(challenge),
                        icon: const Icon(Icons.delete),
                        tooltip: 'Delete Challenge',
                        color: Colors.red,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  void _showCreateChallengeDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateChallengeScreen(),
      ),
    );
  }

  void _publishChallenge(ChallengeModel challenge) {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish Challenge'),
        content: Text(
          'Are you sure you want to publish "${challenge.title}"? This will make it visible to all users.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final updatedChallenge = challenge.copyWith(
                  status: 'active',
                  isActive: true, // Always set to true when publishing
                );
                await challengeService.updateChallenge(updatedChallenge);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Challenge published successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadChallenges();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to publish challenge: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }

  void _viewAnalytics(ChallengeModel challenge) {
    // TODO: Navigate to analytics screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analytics feature coming soon!')),
    );
  }

  void _editChallenge(ChallengeModel challenge) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateChallengeScreen(challengeToEdit: challenge),
      ),
    );
  }

  void _showChallengeDetails(ChallengeModel challenge) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(challenge.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(challenge.description),
            const SizedBox(height: 16),
            Text('Category: ${challenge.category}'),
            Text('Difficulty: ${challenge.difficulty}'),
            Text('Points Reward: ${challenge.pointsReward}'),
            Text('Target: ${challenge.targetCompletions} completions'),
            Text('Participants: ${challenge.participants.length}'),
            Text('Status: ${challenge.status}'),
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

  void _deleteChallenge(ChallengeModel challenge) {
  // Get service reference before the async operation
  final challengeService = Provider.of<ChallengeService>(context, listen: false);

  // capture page context
  final pageContext = context;

  showDialog(
    context: pageContext,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete Challenge'),
      content: Text(
        'Are you sure you want to delete "${challenge.title}"? This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            Navigator.of(dialogContext).pop();
            try {
              await challengeService.deleteChallenge(challenge.id);
              if (mounted) {
                ScaffoldMessenger.of(pageContext).showSnackBar(
                  const SnackBar(
                    content: Text('Challenge deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
                _loadChallenges();
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(pageContext).showSnackBar(
                  SnackBar(
                    content: Text('Failed to delete challenge: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}

  void _showChallengeAnalytics(ChallengeModel challenge) async {
    final challengeService = Provider.of<ChallengeService>(context, listen: false);
    final leaderboardData = challengeService.getLeaderboard(challenge.id);
    
    // Generate organization-specific insights for this challenge
    final insights = _generateOrganizationChallengeInsights(challenge);
   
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
              Text('Points Reward: ${challenge.pointsReward}'),
              const SizedBox(height: 12),
              Text('Leaderboard:', style: TextStyle(fontWeight: FontWeight.bold)),
              if ((leaderboardData['leaderboard'] as List).isNotEmpty)
              ...List.generate(
                (leaderboardData['leaderboard'] as List).length,
                (i) {
                  final entry = leaderboardData['leaderboard'][i];
                  return FutureBuilder<String>(
                    future: _getUserName(entry.key),
                    builder: (context, snapshot) {
                      final userName = snapshot.data ?? 'Unknown User';
                      return Text('${i + 1}. $userName: ${entry.value} pts');
                    },
                  );
                },
              ),
              if ((leaderboardData['leaderboard'] as List).isEmpty)
                const Text('No participants yet', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              Text('Challenge Analytics:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('Total Participants: ${insights['totalParticipants']}'),
              Text('Completed Participants: ${insights['completedParticipants']}'),
              Text('Ongoing Participants: ${insights['ongoingParticipants']}'),
              Text('Completion Rate: ${insights['completionRate'].toStringAsFixed(1)}%'),
              Text('Average Progress: ${insights['averageProgress'].toStringAsFixed(1)} completions'),
              Text('Total Points Awarded: ${insights['totalPointsAwarded']}'),
              Text('Challenge Status: ${insights['challengeStatus']}'),
              Text('Days Remaining: ${insights['daysRemaining']}'),
              Text('Target Completions: ${insights['targetCompletions']}'),
              Text('Points Reward: ${insights['pointsReward']} pts'),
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

  Map<String, dynamic> _generateOrganizationChallengeInsights(ChallengeModel challenge) {
    final now = DateTime.now();
    final totalParticipants = challenge.participants.length;
    final completedParticipants = challenge.completionDates.length;
    final ongoingParticipants = totalParticipants - completedParticipants;
    
    // Calculate total points awarded
    int totalPointsAwarded = 0;
    for (final entry in challenge.leaderboard.entries) {
      final userProgress = entry.value;
      if (userProgress >= challenge.targetCompletions) {
        totalPointsAwarded += challenge.pointsReward;
      }
    }
    
    // Calculate average progress
    double averageProgress = 0.0;
    if (totalParticipants > 0) {
      final totalProgress = challenge.leaderboard.values.fold(0, (sum, progress) => sum + progress);
      averageProgress = totalProgress / totalParticipants;
    }
    
    // Calculate completion rate
    double completionRate = 0.0;
    if (totalParticipants > 0) {
      completionRate = (completedParticipants / totalParticipants) * 100;
    }
    
    // Determine challenge status
    String challengeStatus = 'Active';
    if (challenge.endDate.isBefore(now)) {
      challengeStatus = 'Completed';
    } else if (challenge.startDate.isAfter(now)) {
      challengeStatus = 'Upcoming';
    }
    
    return {
      'totalParticipants': totalParticipants,
      'completedParticipants': completedParticipants,
      'ongoingParticipants': ongoingParticipants,
      'totalPointsAwarded': totalPointsAwarded,
      'averageProgress': averageProgress,
      'completionRate': completionRate,
      'challengeStatus': challengeStatus,
      'daysRemaining': challenge.daysRemaining,
      'targetCompletions': challenge.targetCompletions,
      'pointsReward': challenge.pointsReward,
    };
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green;
      case 'draft':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'active':
        return Icons.play_circle;
      case 'draft':
        return Icons.edit;
      case 'completed':
        return Icons.check_circle;
      default:
        return Icons.circle;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.red;
      case 'social':
        return Colors.blue;
      case 'personal development':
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
      case 'personal development':
        return Icons.psychology;
      default:
        return Icons.stars;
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
        return Colors.grey;
    }
  }
} 