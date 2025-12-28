import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/reward_model.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({Key? key}) : super(key: key);

  Future<List<BadgeModel>> _fetchAllBadges() async {
    final snapshot = await FirebaseFirestore.instance.collection('badges').get();
    return snapshot.docs.map((doc) => BadgeModel.fromMap(doc.data())).toList();
  }

  Future<Set<String>> _fetchUnlockedBadgeIds(String userId) async {
    final snapshot = await FirebaseFirestore.instance.collection('users').doc(userId).collection('unlocked_badges').get();
    return snapshot.docs.map((doc) => doc.id).toSet();
  }

  Future<Map<String, DateTime>> _fetchUnlockedBadgesWithTime(String userId) async {
    final snapshot = await FirebaseFirestore.instance.collection('users').doc(userId).collection('unlocked_badges').get();
    return {
      for (var doc in snapshot.docs)
        doc.id: (doc.data()['unlockedAt'] as Timestamp).toDate(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthService>(context, listen: false).currentUser!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Badges & Achievements'),
      ),
      body: FutureBuilder<List<BadgeModel>>(
        future: _fetchAllBadges(),
        builder: (context, badgeSnapshot) {
          if (badgeSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (badgeSnapshot.hasError) {
            return Center(child: Text('Error loading badges: ${badgeSnapshot.error}'));
          }
          final allBadges = badgeSnapshot.data ?? [];
          print('Fetched ${allBadges.length} badges from Firestore');
          if (allBadges.isEmpty) {
            return const Center(child: Text('No badges found in Firestore. Please add badges to the top-level badges collection.'));
          }
          return FutureBuilder<Map<String, DateTime>>(
            future: _fetchUnlockedBadgesWithTime(user.id),
            builder: (context, unlockedSnapshot) {
              if (unlockedSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (unlockedSnapshot.hasError) {
                return Center(child: Text('Error loading unlocked badges: ${unlockedSnapshot.error}'));
              }
              final unlockedBadges = unlockedSnapshot.data ?? {};
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Icon(
                              Icons.emoji_events,
                              size: 48,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${unlockedBadges.length} Badges Earned',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Keep up the great work!',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'All Badges',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: allBadges.length,
                      itemBuilder: (context, index) {
                        final badge = allBadges[index];
                        final isUnlocked = unlockedBadges.containsKey(badge.id);
                        final unlockedAt = unlockedBadges[badge.id];
                        return _buildBadgeCard(context, badge, isUnlocked, unlockedAt);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBadgeCard(BuildContext context, BadgeModel badge, bool isUnlocked, DateTime? unlockedAt) {
    return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isUnlocked ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.05),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: isUnlocked ? Colors.green.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                child: Icon(
                  Icons.emoji_events,
                  color: isUnlocked ? Colors.green : Colors.grey,
                  size: 36,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                badge.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                badge.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              if (isUnlocked)
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'EARNED',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                    if (unlockedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Unlocked: ${unlockedAt.day}/${unlockedAt.month}/${unlockedAt.year}',
                          style: TextStyle(fontSize: 10, color: Colors.green.shade700),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '+${badge.requiredPoints} pts',
                        style: TextStyle(fontSize: 12, color: Colors.green.shade700, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'LOCKED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
} 