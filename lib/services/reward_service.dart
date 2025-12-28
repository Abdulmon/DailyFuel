import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/reward_model.dart';

class RewardService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<BadgeModel> _badges = [];
  List<MerchandiseModel> _merchandise = [];
  List<RewardTransactionModel> _transactions = [];
  bool _isLoading = false;
  String? _error;

  List<BadgeModel> get badges => _badges;
  List<MerchandiseModel> get merchandise => _merchandise;
  List<RewardTransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadMerchandise() async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('merchandise')
          .where('isAvailable', isEqualTo: true)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _merchandise = snapshot.docs
            .map((doc) => MerchandiseModel.fromMap(doc.data()).copyWith(id: doc.id))
            .toList();
      } else {
        _merchandise = [];
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to load merchandise: $e");
      _merchandise = [];
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> loadMerchandiseWithUserRedemptions(String userId) async {
    _setLoading(true);
    try {
      print('Loading merchandise with user redemptions for: $userId');
      
      // Load base merchandise
      final snapshot = await _firestore
          .collection('merchandise')
          .where('isAvailable', isEqualTo: true)
          .get();

      if (snapshot.docs.isNotEmpty) {
        _merchandise = snapshot.docs
            .map((doc) => MerchandiseModel.fromMap(doc.data()).copyWith(id: doc.id))
            .toList();
        print('Loaded ${_merchandise.length} base merchandise items');
      } else {
        _merchandise = [];
        print('No merchandise items found');
      }

      // Load user's redeemed items
      await loadUserRedeemedItems(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to load merchandise: $e");
      _merchandise = [];
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> loadTransactions(String userId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      _transactions = snapshot.docs
          .map((doc) => RewardTransactionModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();

      _setError(null);
    } catch (e) {
      _setError("Failed to load transactions: $e");
      _transactions = [];
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> initializeUserBadges(String userId) async {
    final predefinedBadges = PredefinedBadges.getAllBadges();
    
    for (final badge in predefinedBadges) {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('badges')
          .add(badge.toMap());
    }
    
    _badges = predefinedBadges;
  }

  Future<void> _initializeMerchandise() async {
    final predefinedMerchandise = PredefinedMerchandise.getAllMerchandise();
    
    for (final item in predefinedMerchandise) {
      await _firestore.collection('merchandise').add(item.toMap());
    }
    
    _merchandise = predefinedMerchandise;
  }

  Future<void> earnPoints(String userId, int points, String reason, {String? habitId, List<Map<String, dynamic>>? userHabits}) async {
    _setLoading(true);
    try {
      final transaction = RewardTransactionModel(
        id: '', // Will be set by Firestore
        userId: userId,
        type: 'points_earned',
        points: points,
        description: reason,
        timestamp: DateTime.now(),
        itemId: habitId,
        metadata: {'habitId': habitId},
      );

      // Add transaction
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .add(transaction.toMap());

      // Update user points
      await _firestore.collection('users').doc(userId).update({
        'points': FieldValue.increment(points),
        'pointHistory': FieldValue.arrayUnion([
          {
            'points': points,
            'reason': reason,
            'date': DateTime.now(),
          }
        ]),
      });

      // Fetch latest user data for accurate badge checks
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();

      // Check for badge unlocks
      await checkAndAwardBadges(userId, userData: userData, userHabits: userHabits);

      // Refresh transactions
      await loadTransactions(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to earn points: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Fetch all badge definitions from the top-level 'badges' collection
  Future<List<BadgeModel>> fetchAllBadgeDefinitions() async {
    final snapshot = await _firestore.collection('badges').get();
    return snapshot.docs.map((doc) => BadgeModel.fromMap(doc.data())).toList();
  }

  /// Fetch all unlocked badge IDs for a user
  Future<Set<String>> fetchUserUnlockedBadgeIds(String userId) async {
    final snapshot = await _firestore.collection('users').doc(userId).collection('unlocked_badges').get();
    return snapshot.docs.map((doc) => doc.id).toSet();
  }

  /// Centralized badge awarding logic
  int pointsForDifficulty(String? difficulty) {
    switch (difficulty) {
      case 'easy':
        return 30;
      case 'medium':
        return 50;
      case 'hard':
        return 100;
      default:
        return 0;
    }
  }

  Future<void> checkAndAwardBadges(String userId, {Map<String, dynamic>? userData, List<Map<String, dynamic>>? userHabits, int? newPoints}) async {
    final allBadges = await fetchAllBadgeDefinitions();
    final unlockedIds = await fetchUserUnlockedBadgeIds(userId);

    // Optionally fetch user data and habits if not provided
    final userDoc = userData != null ? null : await _firestore.collection('users').doc(userId).get();
    final user = userData ?? userDoc?.data() ?? {};
    final habitsSnapshot = userHabits != null ? null : await _firestore.collection('habits').where('userId', isEqualTo: userId).get();
    final habits = userHabits ?? habitsSnapshot?.docs.map((doc) => doc.data()).toList() ?? [];
    final points = user['points'] ?? 0;

    for (final badge in allBadges) {
      if (unlockedIds.contains(badge.id)) continue;
      if (await _userMeetsRequirement(user, habits, badge, points)) {
        final badgePoints = pointsForDifficulty(badge.difficulty);
        // Award badge
        await _firestore.collection('users').doc(userId).collection('unlocked_badges').doc(badge.id).set({
          'unlockedAt': DateTime.now(),
          'pointsAwarded': badgePoints,
        });
        // Award points
        await _firestore.collection('users').doc(userId).update({
          'points': FieldValue.increment(badgePoints),
        });
        // Log transaction
        final transaction = RewardTransactionModel(
          id: '',
          userId: userId,
          type: 'badge_earned',
          points: badgePoints,
          description: 'Badge unlocked: ${badge.name}',
          timestamp: DateTime.now(),
          itemId: badge.id,
          metadata: {'badgeId': badge.id},
        );
        await _firestore.collection('users').doc(userId).collection('transactions').add(transaction.toMap());
      }
    }
  }

  /// Helper to check if user meets badge requirement (expand as needed)
  Future<bool> _userMeetsRequirement(Map<String, dynamic> user, List<Map<String, dynamic>> habits, BadgeModel badge, int points) async {
    switch (badge.id) {
      case 'first_habit':
        // Earned when user completes their first habit (with points)
        final completedHabits = habits.where((h) => (h['completedDates'] ?? []).isNotEmpty).length;
        return completedHabits >= 1;
      case 'week_streak':
        return habits.any((h) => (h['streakCount'] ?? 0) >= 7);
      case 'month_streak':
        return habits.any((h) => (h['streakCount'] ?? 0) >= 30);
      case 'streak_legend':
        return habits.any((h) => (h['streakCount'] ?? 0) >= 100);
      case 'eco_starter':
        // Require 10 completed environmental habits
        final completedEnvHabits = habits.where((h) => h['category'] == 'Environmental' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedEnvHabits >= 10;
      case 'eco_warrior':
        final completedEnvHabits2 = habits.where((h) => h['category'] == 'Environmental' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedEnvHabits2 >= 50;
      case 'eco_master':
        final completedEnvHabits3 = habits.where((h) => h['category'] == 'Environmental' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedEnvHabits3 >= 100;
      case 'health_beginner':
        // Require 10 completed health habits
        final completedHealthHabits = habits.where((h) => h['category'] == 'Health' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedHealthHabits >= 10;
      case 'health_enthusiast':
        final completedHealthHabits2 = habits.where((h) => h['category'] == 'Health' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedHealthHabits2 >= 50;
      case 'health_master':
        final completedHealthHabits3 = habits.where((h) => h['category'] == 'Health' && (h['completedDates'] ?? []).isNotEmpty).length;
        return completedHealthHabits3 >= 100;
      case 'challenge_champion':
        // Complete 5 community challenges
        final completedChallenges = (user['completedChallenges'] ?? 0);
        return completedChallenges >= 5;
      case 'point_collector':
        return points >= 1000;
      case 'community_leader':
        final events = (user['joinedEvents'] ?? []) as List;
        return events.length >= 10;
      default:
        return false;
    }
  }

  Future<void> purchaseMerchandise(String userId, String merchandiseId) async {
    _setLoading(true);
    try {
      final merchandise = _merchandise.firstWhere((item) => item.id == merchandiseId);
      
      // Check if user has enough points
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      final currentPoints = userData?['points'] ?? 0;

      if (currentPoints < merchandise.pointsRequired) {
        throw Exception('Insufficient points');
      }

      // Check if merchandise is available
      if (!merchandise.isAvailable) {
        throw Exception('Merchandise not available');
      }

      // Deduct points
      await _firestore.collection('users').doc(userId).update({
        'points': FieldValue.increment(-merchandise.pointsRequired),
      });

      // Create transaction
      final transaction = RewardTransactionModel(
        id: '',
        userId: userId,
        type: 'merchandise_purchased',
        points: -merchandise.pointsRequired,
        description: 'Purchased: ${merchandise.name}',
        timestamp: DateTime.now(),
        itemId: merchandiseId,
        metadata: {
          'merchandiseId': merchandiseId,
          'originalPrice': merchandise.originalPrice,
          'discountedPrice': merchandise.discountedPrice,
        },
      );

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .add(transaction.toMap());

      // Refresh transactions
      await loadTransactions(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to purchase merchandise: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  List<BadgeModel> getUnlockedBadges() {
    return _badges.where((badge) => badge.isUnlocked).toList();
  }

  List<MerchandiseModel> getMerchandiseByCategory(String category) {
    return _merchandise.where((item) => item.category == category).toList();
  }

  List<MerchandiseModel> getAffordableMerchandise(int userPoints) {
    return _merchandise.where((item) => 
      item.pointsRequired <= userPoints && item.isAvailable
    ).toList();
  }

  Map<String, dynamic> generateRewardInsights(String userId) {
    final unlockedBadges = getUnlockedBadges();
    final transactions = _transactions;
    
    if (transactions.isEmpty) {
      return {
        'totalPointsEarned': 0,
        'totalPointsSpent': 0,
        'currentBalance': 0,
        'unlockedBadges': 0,
        'purchases': 0,
        'favoriteCategory': null,
      };
    }

    int totalPointsEarned = 0;
    int totalPointsSpent = 0;
    int purchases = 0;
    final categoryCount = <String, int>{};

    for (final transaction in transactions) {
      if (transaction.points > 0) {
        totalPointsEarned += transaction.points;
      } else {
        totalPointsSpent += transaction.points.abs();
      }

      if (transaction.type == 'merchandise_purchased') {
        purchases++;
      }

      if (transaction.type == 'badge_earned') {
        final badge = _badges.firstWhere((b) => b.id == transaction.itemId,
          orElse: () => BadgeModel(
            id: '',
            name: '',
            description: '',
            iconName: '',
            category: 'Unknown',
            requiredPoints: 0,
          ));
        categoryCount[badge.category] = (categoryCount[badge.category] ?? 0) + 1;
      }
    }

    final favoriteCategory = categoryCount.isNotEmpty 
      ? categoryCount.entries.reduce((a, b) => a.value > b.value ? a : b).key
      : null;

    return {
      'totalPointsEarned': totalPointsEarned,
      'totalPointsSpent': totalPointsSpent,
      'currentBalance': totalPointsEarned - totalPointsSpent,
      'unlockedBadges': unlockedBadges.length,
      'purchases': purchases,
      'favoriteCategory': favoriteCategory,
    };
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!loading) {
      notifyListeners();
    }
  }

  Future<String?> redeemMerchandise(String userId, String itemId, int pointsCost) async {
    _setLoading(true);
    try {
      // Find the merchandise item
      final item = _merchandise.firstWhere((item) => item.id == itemId);
      
      if (!item.isAvailable) {
        throw Exception('Item is not available');
      }
      
      // Check if user has already redeemed this item
      if (item.isRedeemed) {
        throw Exception('You have already redeemed this item');
      }
      
      // Check if user has enough points
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      final currentPoints = userData?['points'] ?? 0;
      
      if (currentPoints < pointsCost) {
        throw Exception('Insufficient points. You have $currentPoints points, but need $pointsCost points.');
      }
      
      // Generate a consistent discount code
      final discountCode = _generateConsistentDiscountCode(item);
      
      // Create transaction record
      final transaction = RewardTransactionModel(
        id: '', // Will be set by Firestore
        userId: userId,
        type: 'merchandise_purchased',
        points: -pointsCost,
        description: 'Redeemed ${item.name}',
        timestamp: DateTime.now(),
        itemId: itemId,
        metadata: {
          'itemName': item.name,
          'itemCategory': item.category,
          'originalPrice': item.originalPrice,
          'discountedPrice': item.discountedPrice,
          'discountCode': discountCode,
        },
      );
      
      // Save transaction first
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .add(transaction.toMap());
      
      // Save redeemed item to user's collection
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('redeemed_items')
          .doc(itemId)
          .set({
        'itemId': itemId,
        'itemName': item.name,
        'discountCode': discountCode,
        'redeemedAt': DateTime.now(),
        'pointsSpent': pointsCost,
      });
      
      // Then update user points (atomic operation)
      await _firestore.collection('users').doc(userId).update({
        'points': FieldValue.increment(-pointsCost),
      });
      
      // Update local state
      _transactions.insert(0, transaction);
      
      // Update merchandise item to show as redeemed
      final itemIndex = _merchandise.indexWhere((m) => m.id == itemId);
      if (itemIndex != -1) {
        _merchandise[itemIndex] = _merchandise[itemIndex].copyWith(
          isRedeemed: true,
          discountCode: discountCode,
        );
      }
      
      print('Successfully redeemed ${item.name} for $pointsCost points. New balance: ${currentPoints - pointsCost}');
      
      _setError(null);
      return discountCode;
    } catch (e) {
      _setError("Failed to redeem merchandise: $e");
      return null;
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  String _generateConsistentDiscountCode(MerchandiseModel item) {
    // Create a consistent code based on item ID and name
    final baseCode = item.id.toUpperCase().replaceAll('_', '');
    final nameCode = item.name.split(' ').map((word) => word[0]).join('').toUpperCase();
    return '${baseCode}${nameCode}${item.pointsRequired}';
  }

  void _setError(String? errorMessage) {
    _error = errorMessage;
    notifyListeners(); // UI should check if (mounted) after async calls
  }

  Future<void> loadUserRedeemedItems(String userId) async {
    try {
      print('Loading redeemed items for user: $userId');
      
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('redeemed_items')
          .get();

      final redeemedItems = snapshot.docs.map((doc) => doc.data()).toList();
      print('Found ${redeemedItems.length} redeemed items');
      
      // Update merchandise with redemption status
      _merchandise = _merchandise.map((item) {
        final redeemedItem = redeemedItems.firstWhere(
          (redeemed) => redeemed['itemId'] == item.id,
          orElse: () => {},
        );
        
        if (redeemedItem.isNotEmpty) {
          print('Marking item ${item.name} as redeemed with code: ${redeemedItem['discountCode']}');
          return item.copyWith(
            isRedeemed: true,
            discountCode: redeemedItem['discountCode'],
          );
        }
        return item;
      }).toList();
      
      print('Updated merchandise list. Total items: ${_merchandise.length}');
      print('Redeemed items: ${_merchandise.where((item) => item.isRedeemed).length}');
      
      notifyListeners();
    } catch (e) {
      print('Error loading user redeemed items: $e');
    }
  }
} 