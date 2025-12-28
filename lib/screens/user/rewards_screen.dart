import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/reward_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/models/reward_model.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({Key? key}) : super(key: key);

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadRewards();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRewards() async {
    final rewardService = Provider.of<RewardService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    await rewardService.loadMerchandiseWithUserRedemptions(authService.currentUser!.id);
    await rewardService.loadTransactions(authService.currentUser!.id);
    
    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rewardService = Provider.of<RewardService>(context);
    final String? errorMsg = rewardService.error;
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
                          onPressed: _loadRewards,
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
                          Tab(text: 'Points'),
                          Tab(text: 'Badges'),
                          Tab(text: 'Store'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildPointsTab(),
                          _buildBadgesTab(),
                          _buildStoreTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildPointsTab() {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        final user = authService.currentUser!;
        
        return RefreshIndicator(
          onRefresh: _loadRewards,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Points summary card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.stars,
                          size: 48,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${user.points}',
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'Total Points',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Quick stats
                Row(
                  children: [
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
                            return _buildStatCard('Badges Earned', '...', Icons.emoji_events, Colors.amber);
                          }
                          return _buildStatCard('Badges Earned', '${snapshot.data}', Icons.emoji_events, Colors.amber);
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Events Joined',
                        '${user.joinedEvents.length}',
                        Icons.event,
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Recent transactions
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                Consumer<RewardService>(
                  builder: (context, rewardService, child) {
                    // Only show badge unlocks and store purchases in recent activity
                    final transactions = rewardService.transactions
                        .where((t) => t.type == 'badge_earned' || t.type == 'merchandise_purchased')
                        .take(10)
                        .toList();
                    
                    if (transactions.isEmpty) {
                      return const Center(
                        child: Column(
                          children: [
                            Icon(Icons.history, size: 48, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              'No badges or purchases yet',
                              style: TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                            Text(
                              'Earn badges and make purchases to see activity here!',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }
                    
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        return _buildTransactionItem(transactions[index]);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBadgesTab() {
    final user = Provider.of<AuthService>(context, listen: false).currentUser!;
    return FutureBuilder<List<BadgeModel>>(
      future: FirebaseFirestore.instance.collection('badges').get().then((snapshot) => snapshot.docs.map((doc) => BadgeModel.fromMap(doc.data())).toList()),
      builder: (context, badgeSnapshot) {
        if (!badgeSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final allBadges = badgeSnapshot.data!;
        return FutureBuilder<Map<String, DateTime>>(
          future: FirebaseFirestore.instance.collection('users').doc(user.id).collection('unlocked_badges').get().then((snapshot) => {
            for (var doc in snapshot.docs)
              doc.id: (doc.data()['unlockedAt'] as Timestamp).toDate(),
          }),
          builder: (context, unlockedSnapshot) {
            if (!unlockedSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final unlockedBadges = unlockedSnapshot.data!;
            if (allBadges.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No badges yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Complete challenges and habits to earn badges!',
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                int crossAxisCount = 2;
                double width = constraints.maxWidth;
                if (width > 600) crossAxisCount = 3;
                if (width > 900) crossAxisCount = 4;
                return RefreshIndicator(
                  onRefresh: _loadRewards,
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.78, // Taller cards
                    ),
                    itemCount: allBadges.length,
                    itemBuilder: (context, index) {
                      final badge = allBadges[index];
                      final isUnlocked = unlockedBadges.containsKey(badge.id);
                      final unlockedAt = unlockedBadges[badge.id];
                      return GestureDetector(
                        onTap: () => _showBadgeDetails(badge, isUnlocked, unlockedAt),
                        child: _buildBadgeCard(badge, isUnlocked, unlockedAt, compact: true),
                      );
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStoreTab() {
    return Consumer<RewardService>(
      builder: (context, rewardService, child) {
        final merchandise = rewardService.merchandise;
        final authService = Provider.of<AuthService>(context, listen: false);
        final userPoints = authService.currentUser!.points;
        
        if (merchandise.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.store_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Store coming soon!',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Environmental merchandise will be available soon.',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        
        return LayoutBuilder(
          builder: (context, constraints) {
            int crossAxisCount = 2;
            double width = constraints.maxWidth;
            if (width > 600) crossAxisCount = 3;
            if (width > 900) crossAxisCount = 4;
            return RefreshIndicator(
              onRefresh: _loadRewards,
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.57, // Taller cards
                ),
                itemCount: merchandise.length,
                itemBuilder: (context, index) {
                  final item = merchandise[index];
                  return _buildMerchandiseCard(item, userPoints, compact: true);
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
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
        ),
      ),
    );
  }

  Widget _buildTransactionItem(RewardTransactionModel transaction) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: transaction.type == 'points_earned' 
              ? Colors.green 
              : transaction.type == 'badge_earned' 
                ? Colors.amber
              : Colors.red,
          child: Icon(
            transaction.type == 'points_earned' ? Icons.add : transaction.type == 'badge_earned' ? Icons.emoji_events : Icons.remove,
            color: Colors.white,
          ),
        ),
        title: Text(transaction.description),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
          DateFormat('MMM dd, yyyy HH:mm').format(transaction.timestamp),
            ),
            if (transaction.metadata.containsKey('discountCode'))
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.card_giftcard, size: 16, color: Colors.green),
                        const SizedBox(width: 4),
                        const Text('Code: '),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: SelectableText(
                        transaction.metadata['discountCode'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        trailing: Text(
          '${transaction.type == 'points_earned' ? '+' : transaction.type == 'badge_earned' ? '' : '-'}${transaction.points}',
          style: TextStyle(
            color: transaction.type == 'points_earned' ? Colors.green : transaction.type == 'badge_earned' ? Colors.amber : Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildBadgeCard(BadgeModel badge, bool isUnlocked, DateTime? unlockedAt, {bool compact = false}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Opacity(
        opacity: isUnlocked ? 1.0 : 0.4,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: compact ? 60 : 80,
              height: compact ? 60 : 80,
              decoration: BoxDecoration(
                color: _getBadgeColor(badge.category).withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isUnlocked ? _getBadgeColor(badge.category) : Colors.grey,
                  width: 3,
                ),
              ),
              child: Icon(
                _getBadgeIcon(badge.category),
                size: compact ? 28 : 40,
                color: isUnlocked ? _getBadgeColor(badge.category) : Colors.grey,
              ),
            ),
            SizedBox(height: compact ? 10 : 16),
            Text(
              badge.name,
              style: TextStyle(
                fontSize: compact ? 13 : 16,
                fontWeight: FontWeight.bold,
                color: isUnlocked ? Colors.black : Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: compact ? 5 : 8),
            Text(
              badge.description,
              style: TextStyle(
                fontSize: compact ? 10 : 12,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: compact ? 5 : 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 2 : 4),
              decoration: BoxDecoration(
                color: isUnlocked ? _getBadgeColor(badge.category) : Colors.grey,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge.category,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 8 : 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (isUnlocked && unlockedAt != null)
              Padding(
                padding: EdgeInsets.only(top: compact ? 4.0 : 8.0),
                child: Text(
                  'Unlocked: ${unlockedAt.day}/${unlockedAt.month}/${unlockedAt.year}',
                  style: TextStyle(color: Colors.green.shade700, fontSize: compact ? 8 : 10),
                ),
              ),
            if (!isUnlocked)
              Padding(
                padding: EdgeInsets.only(top: compact ? 4.0 : 8.0),
                child: Text(
                  'Locked',
                  style: TextStyle(
                    color: Colors.red.shade300,
                    fontWeight: FontWeight.bold,
                    fontSize: compact ? 10 : 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMerchandiseCard(MerchandiseModel item, int userPoints, {bool compact = false}) {
    final canAfford = userPoints >= item.pointsRequired && !item.isRedeemed;
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Item image placeholder
          Container(
            height: compact ? 80 : 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: item.isRedeemed ? Colors.grey.shade300 : Colors.grey.shade200,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    _getMerchandiseIcon(item.category),
                    size: compact ? 32 : 48,
                    color: item.isRedeemed ? Colors.grey.shade500 : Colors.grey.shade600,
                  ),
                ),
                if (item.isRedeemed)
                  Positioned(
                    top: compact ? 4 : 8,
                    right: compact ? 4 : 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 2 : 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'REDEEMED',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 8 : 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // Item details
          Padding(
            padding: EdgeInsets.all(compact ? 6 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: compact ? 12 : 16,
                    fontWeight: FontWeight.bold,
                    color: item.isRedeemed ? Colors.grey.shade600 : Colors.black,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: compact ? 2 : 4),
                Text(
                  item.description,
                  style: TextStyle(
                    fontSize: compact ? 9 : 12,
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: compact ? 4 : 8),
                Row(
                  children: [
                    Icon(Icons.stars, size: compact ? 12 : 16, color: Colors.amber),
                    SizedBox(width: compact ? 2 : 4),
                    Text(
                      '${item.pointsRequired} pts',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                        fontSize: compact ? 10 : 14,
                      ),
                    ),
                    const Spacer(),
                    if (item.isAvailable && !item.isRedeemed)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: compact ? 1 : 2),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'In Stock',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 7 : 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 4 : 8),
                
                // Price information
                Row(
                  children: [
                    Text(
                      '\$${item.originalPrice.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: compact ? 10 : 14,
                        color: Colors.grey.shade500,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    SizedBox(width: compact ? 4 : 8),
                    Text(
                      '\$${item.discountedPrice.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: compact ? 12 : 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 4 : 8),
                
                // Only show discount code if item is redeemed
                if (item.isRedeemed && item.discountCode != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _showDiscountCodeDialog(item),
                      icon: const Icon(Icons.card_giftcard, size: 16),
                      label: const Text('View Code'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                
                //const SizedBox(height: 8),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: item.isRedeemed 
                        ? null 
                        : (canAfford && item.isAvailable ? () => _redeemItem(item) : null),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: item.isRedeemed 
                          ? Colors.grey.shade400 
                          : (canAfford ? Colors.green : Colors.grey),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 8),
                    ),
                    child: Text(
                      item.isRedeemed 
                          ? 'Already Redeemed'
                          : (canAfford ? 'Redeem' : 'Not Enough Points'),
                      style: TextStyle(fontSize: compact ? 10 : 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _redeemItem(MerchandiseModel item) async {
    final rewardService = Provider.of<RewardService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    try {
      // Ensure points are deducted
      await rewardService.redeemMerchandise(
        authService.currentUser!.id,
        item.id,
        item.pointsRequired,
      );
      
      if (mounted) {
        // Refresh user data to update points instantly
        await authService.refreshUserData();
        
        // Refresh transactions to show the new purchase
        await rewardService.loadTransactions(authService.currentUser!.id);
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully redeemed ${item.name}! Points deducted: ${item.pointsRequired}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'View Transaction',
              textColor: Colors.white,
              onPressed: () {
                // Switch to Points tab to show the transaction
                _tabController.animateTo(0); // Points tab
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to redeem item: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getBadgeColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.red;
      case 'social':
        return Colors.blue;
      case 'achievement':
        return Colors.purple;
      case 'beginner':
        return Colors.orange;
      case 'streak':
        return Colors.amber;
      case 'challenges':
        return Colors.indigo;
      case 'points':
        return Colors.pink;
      case 'community':
        return Colors.cyan;
      default:
        return Colors.teal;
    }
  }

  IconData _getBadgeIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Icons.eco;
      case 'health':
        return Icons.favorite;
      case 'social':
        return Icons.people;
      case 'achievement':
        return Icons.emoji_events;
      case 'beginner':
        return Icons.play_arrow;
      case 'streak':
        return Icons.local_fire_department;
      case 'challenges':
        return Icons.emoji_events;
      case 'points':
        return Icons.stars;
      case 'community':
        return Icons.groups;
      default:
        return Icons.stars;
    }
  }

  IconData _getMerchandiseIcon(String category) {
    switch (category.toLowerCase()) {
      case 'clothing':
        return Icons.checkroom;
      case 'accessories':
        return Icons.watch;
      case 'home':
        return Icons.home;
      case 'books':
        return Icons.book;
      default:
        return Icons.shopping_bag;
    }
  }

  void _showBadgeDetails(BadgeModel badge, bool isUnlocked, DateTime? unlockedAt) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _getBadgeIcon(badge.category),
              color: isUnlocked ? _getBadgeColor(badge.category) : Colors.grey,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(badge.name)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(badge.description),
            const SizedBox(height: 12),
            Text('Category: ${badge.category}'),
            const SizedBox(height: 8),
            Text('Required Points: ${badge.requiredPoints}'),
            const SizedBox(height: 8),
            if (isUnlocked && unlockedAt != null)
              Text('Unlocked: ${unlockedAt.toLocal().toString().split(" ")[0]}', style: const TextStyle(color: Colors.green)),
            if (!isUnlocked)
              const Text('Status: Locked', style: TextStyle(color: Colors.red)),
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

  void _showDiscountCodeDialog(MerchandiseModel item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.card_giftcard, color: Colors.green),
            const SizedBox(width: 8),
            const Text('Discount Code'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Use this code for a discount on ${item.name}:',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Column(
                children: [
                  SelectableText(
                    item.discountCode!,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Colors.green.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to copy',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Show this code at checkout to claim your discount!',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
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
} 