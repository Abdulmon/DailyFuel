import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/habit_model.dart';
import 'package:dailyfuel_fyp/models/user_model.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/reward_service.dart';

class HabitService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  ChallengeService? _challengeService;
  RewardService? _rewardService;

  List<HabitModel> _habits = [];
  bool _isLoading = false;
  String? _error;

  List<HabitModel> get habits => _habits;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Set the challenge service for integration
  void setChallengeService(ChallengeService challengeService) {
    _challengeService = challengeService;
  }

  /// Set the reward service for integration
  void setRewardService(RewardService rewardService) {
    _rewardService = rewardService;
  }

  Future<void> initializeHabits(String userId) async {
    _setLoading(true);
    try {
      print('Initializing habits for user: $userId');
      
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .get();

      print('Found ${snapshot.docs.length} habits for user $userId');

      if (snapshot.docs.isNotEmpty) {
        _habits = snapshot.docs
            .map((doc) {
              try {
                return HabitModel.fromMap(doc.data()).copyWith(id: doc.id);
              } catch (e) {
                print('Error parsing habit ${doc.id}: $e');
                return null;
              }
            })
            .where((habit) => habit != null)
            .cast<HabitModel>()
            .toList();
      } else {
        _habits = [];
      }

      print('Successfully loaded ${_habits.length} habits');
      _setError(null);
    } catch (e) {
      print('Error initializing habits: $e');
      _setError("Failed to load habits: $e");
      _habits = [];
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> addHabit(HabitModel habit) async {
    _setLoading(true);
    try {
      final userId = habit.userId;
      // Check for duplicate by name (case-insensitive)
      final existing = _habits.any((h) => h.name.toLowerCase() == habit.name.toLowerCase());
      if (existing) {
        _setError('You already have a habit with this name!');
        _setLoading(false);
        return;
      }
      HabitModel newHabit;
      // If habit has a custom ID (like challenge habits), use it
      if (habit.id.startsWith('challenge_')) {
        // This is a challenge habit with custom ID, use the custom ID
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('habits')
            .doc(habit.id)
            .set(habit.toMap());
        newHabit = habit;
        print('Added challenge habit with custom ID: ${newHabit.id}');
      } else {
        // This is a regular habit, let Firestore generate ID
        final docRef = await _firestore
            .collection('users')
            .doc(userId)
            .collection('habits')
            .add(habit.toMap());
        newHabit = habit.copyWith(id: docRef.id);
        print('Added regular habit with Firestore ID: ${newHabit.id}');
      }
      _habits.add(newHabit);
      _setError(null);
    } catch (e) {
      print('Error adding habit: ${e.toString()}');
      _setError("Failed to add habit: ${e.toString()}");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> updateHabit(HabitModel habit) async {
    _setLoading(true);
    try {
      final userId = habit.userId;
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(habit.id)
          .update(habit.toMap());

      final index = _habits.indexWhere((h) => h.id == habit.id);
      if (index != -1) {
        _habits[index] = habit;
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to update habit: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> deleteHabit(String habitId, String userId) async {
    _setLoading(true);
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(habitId)
          .delete();
      _habits.removeWhere((habit) => habit.id == habitId);

      _setError(null);
    } catch (e) {
      _setError("Failed to delete habit: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Returns true if points were awarded, false if not (e.g., within 24 hours)
  Future<bool> markHabitAsCompleted(String habitId, UserModel user, {Map<String, dynamic>? envMetrics, AuthService? authService}) async {
    final habitIndex = _habits.indexWhere((habit) => habit.id == habitId);
    if (habitIndex == -1) return false;

    final habit = _habits[habitIndex];
    final userId = habit.userId;
    final today = DateTime.now();
    final formattedToday = DateTime(today.year, today.month, today.day);
    final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final alreadyCompleted = habit.completedDates.any((date) {
      final formattedDate = DateTime(date.year, date.month, date.day);
      return formattedDate.isAtSameMomentAs(formattedToday);
    });
    if (alreadyCompleted) return false;

    _setLoading(true);
    try {
      int newStreakCount = habit.streakCount;

      if (habit.completedDates.isNotEmpty) {
        final lastCompletion =
            habit.completedDates.reduce((a, b) => a.isAfter(b) ? a : b);
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        final formattedLast = DateTime(
            lastCompletion.year, lastCompletion.month, lastCompletion.day);

        if (formattedLast.isAtSameMomentAs(yesterday)) {
          newStreakCount += 1;
        } else {
          newStreakCount = 1;
        }
      } else {
        newStreakCount = 1;
      }

      final updatedDates = List<DateTime>.from(habit.completedDates)
        ..add(DateTime.now());
      final monthKey = habit.getMonthlyProgressKey();
      final progress = Map<String, int>.from(habit.progress);
      progress[monthKey] = (progress[monthKey] ?? 0) + 1;

      // Environmental metrics
      final updatedEnvMetrics = Map<String, Map<String, dynamic>>.from(habit.environmentalMetrics);
      if (envMetrics != null && habit.category == 'Environmental') {
        updatedEnvMetrics[todayKey] = envMetrics;
      }

      final updatedHabit = habit.copyWith(
        completedDates: updatedDates,
        streakCount: newStreakCount,
        progress: progress,
        environmentalMetrics: updatedEnvMetrics,
      );

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(updatedHabit.id)
          .update(updatedHabit.toMap());

      _habits[habitIndex] = updatedHabit;
      _setError(null);

      // Re-fetch habits from Firestore to ensure badge logic uses latest data
      final refreshedSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .get();
      final refreshedHabits = refreshedSnapshot.docs.map((doc) => doc.data()).toList();

      // Update challenge progress if challenge service is available
      if (_challengeService != null) {
        try {
          // For challenge habits, pass the challenge ID instead of the habit ID
          String challengeId = habitId;
          if (habit.tags.contains('challenge')) {
            // Extract challenge ID from habit tags
            challengeId = habit.tags.firstWhere((tag) => tag != 'challenge' && tag != habit.category.toLowerCase(), orElse: () => '');
            if (challengeId.isNotEmpty) {
              // Use the challenge ID format that onHabitCompleted expects
              challengeId = 'challenge_$challengeId';
            }
          }
          
          await _challengeService!.onHabitCompleted(user.id, challengeId);
          await _challengeService!.checkAndAwardChallengeCompletion(user.id);
          
          // Check if this is a challenge habit and if it's completed
          if (habit.tags.contains('challenge')) {
            final challengeId = habit.tags.firstWhere((tag) => tag != 'challenge' && tag != habit.category.toLowerCase(), orElse: () => '');
            if (challengeId.isNotEmpty) {
              final challenge = _challengeService!.getChallengeById(challengeId);
              if (challenge != null) {
                final userProgress = challenge.leaderboard[user.id] ?? 0;
                print('Challenge progress check: $userProgress / ${challenge.targetCompletions}');
                if (userProgress >= challenge.targetCompletions) {
                  // Challenge completed! Award points and remove habit
                  if (authService != null) {
                    authService.addPoints(challenge.pointsReward);
                  }
                  // Remove the challenge habit
                  await deleteHabit(habit.id, user.id);
                  print('Challenge completed! Awarded ${challenge.pointsReward} points and removed habit.');
                  
                  print('🎉 Challenge "${challenge.title}" completed! User earned ${challenge.pointsReward} points!');
                } else {
                  print('Challenge not yet completed: $userProgress / ${challenge.targetCompletions}');
                }
              }
            }
          }
        } catch (e) {
          print('Error updating challenge progress: $e');
        }
      }

      // Award points for any completion after the first (not on first completion)
      final isChallengeHabit = habit.tags.contains('challenge');
      if (updatedDates.length > 1 && authService != null && !isChallengeHabit) {
        // Award points - not the first completion
        print('Awarding ${habit.pointsPerCompletion} points for habit "${habit.name}" (completion #${updatedDates.length})');
        // Check for badge unlocks after awarding points
        if (_rewardService != null) {
          await _rewardService!.earnPoints(user.id, habit.pointsPerCompletion, 'Completed habit: ${habit.name}', habitId: habit.id, userHabits: refreshedHabits);
        }
        // Refresh user data to update points in UI
        if (authService != null) {
          await authService.refreshUserData();
        }
        return true;
      } else {
        // No points awarded - first completion or challenge habit
        if (updatedDates.length <= 1) {
          print('No points awarded for habit "${habit.name}" - first completion');
        } else if (isChallengeHabit) {
          print('No points awarded for challenge habit "${habit.name}" - points only awarded on challenge completion');
        }
        // Even if no points awarded, check for badge unlocks (for first habit, etc.)
        if (_rewardService != null) {
          await _rewardService!.earnPoints(user.id, 0, 'Completed habit: ${habit.name}', habitId: habit.id, userHabits: refreshedHabits);
        }
        // Refresh user data to update points in UI
        if (authService != null) {
          await authService.refreshUserData();
        }
      }
      return false;
    } catch (e) {
      _setError("Failed to mark habit as completed: $e");
      return false;
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> unmarkHabitAsCompleted(String habitId, {UserModel? user, AuthService? authService}) async {
    final habitIndex = _habits.indexWhere((habit) => habit.id == habitId);
    if (habitIndex == -1) return;

    final habit = _habits[habitIndex];
    final userId = habit.userId;
    final today = DateTime.now();
    final formattedToday = DateTime(today.year, today.month, today.day);
    final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final updatedDates = List<DateTime>.from(habit.completedDates)
      ..removeWhere((date) {
        final formattedDate = DateTime(date.year, date.month, date.day);
        return formattedDate.isAtSameMomentAs(formattedToday);
      });
    final updatedEnvMetrics = Map<String, Map<String, dynamic>>.from(habit.environmentalMetrics)
      ..remove(todayKey);

    // Recalculate streak
    int newStreakCount = 0;
    if (updatedDates.isNotEmpty) {
      // Find the most recent streak
      updatedDates.sort((a, b) => b.compareTo(a));
      DateTime prev = updatedDates.first;
      newStreakCount = 1;
      for (int i = 1; i < updatedDates.length; i++) {
        if (prev.difference(updatedDates[i]).inDays == 1) {
          newStreakCount++;
          prev = updatedDates[i];
        } else {
          break;
        }
      }
    }

    // Update progress
    final monthKey = habit.getMonthlyProgressKey();
    final progress = Map<String, int>.from(habit.progress);
    progress[monthKey] = (progress[monthKey] ?? 1) - 1;
    if (progress[monthKey]! < 0) progress[monthKey] = 0;

    final updatedHabit = habit.copyWith(
      completedDates: updatedDates,
      streakCount: newStreakCount,
      progress: progress,
      environmentalMetrics: updatedEnvMetrics,
    );

    _setLoading(true);
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('habits')
          .doc(updatedHabit.id)
          .update(updatedHabit.toMap());
      _habits[habitIndex] = updatedHabit;
      _setError(null);
      
      // Update challenge progress if challenge service is available
      if (_challengeService != null) {
        try {
          // For challenge habits, pass the challenge ID instead of the habit ID
          String challengeId = habitId;
          if (habit.tags.contains('challenge')) {
            // Extract challenge ID from habit tags
            challengeId = habit.tags.firstWhere((tag) => tag != 'challenge' && tag != habit.category.toLowerCase(), orElse: () => '');
            if (challengeId.isNotEmpty) {
              // Use the challenge ID format that onHabitUnmarked expects
              challengeId = 'challenge_$challengeId';
            }
          }
          
          await _challengeService!.onHabitUnmarked(user?.id ?? '', challengeId);
        } catch (e) {
          print('Error updating challenge progress: $e');
        }
      }
      
      // Only deduct points if they were actually awarded (i.e., not the first completion)
      if (user != null && authService != null && !habit.tags.contains('challenge')) {
        // Points were awarded if the habit had more than one completion before unmarking
        if (habit.completedDates.length > 1) {
          authService.addPoints(-habit.pointsPerCompletion, reason: 'Habit unmarked');
        } else {
          // No points were awarded for the first completion, so don't deduct anything
          print('Not deducting points for habit "${habit.name}" - first completion');
        }
      }
    } catch (e) {
      _setError("Failed to unmark habit as completed: $e");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  List<HabitModel> getHabitsForCategory(String category) {
    return _habits.where((habit) => habit.category == category).toList();
  }

  /// Fetch a habit template by ID from Firestore (habit_templates collection)
  Future<HabitModel?> getHabitTemplateById(String habitId) async {
    try {
      final doc = await _firestore.collection('habit_templates').doc(habitId).get();
      if (doc.exists) {
        return HabitModel.fromMap(doc.data()!).copyWith(id: doc.id);
      }
      return null;
    } catch (e) {
      print('Error fetching habit template: $e');
      return null;
    }
  }

  // PERSONALIZATION ALGORITHM - Hybrid Recommendation System
  Future<List<HabitModel>> getRecommendedHabits(String userId, {int limit = 5, Set<String>? notInterested}) async {
    try {
      // Get all available habits
      final allHabits = PredefinedHabits.getAllHabits(userId);
      final userHabits = _habits.map((h) => h.id).toSet();
      
      // Filter out habits user already has
      final availableHabits = allHabits.where((h) => !userHabits.contains(h.id) && (notInterested == null || !notInterested.contains(h.id))).toList();
      
      if (availableHabits.isEmpty) return [];

      // Get user preferences from current habits
      final userPreferences = _getUserPreferences();
      
      // Get similar users' habits (Collaborative Filtering)
      final collaborativeRecommendations = await _getCollaborativeRecommendations(userId, availableHabits, notInterested: notInterested);
      
      // Get content-based recommendations
      final contentRecommendations = _getContentBasedRecommendations(availableHabits, userPreferences);
      
      // Combine and rank recommendations
      final combinedRecommendations = _combineRecommendations(
        collaborativeRecommendations, 
        contentRecommendations, 
        availableHabits,
        userPreferences
      );
      
      return combinedRecommendations.take(limit).toList();
    } catch (e) {
      print('Error getting recommendations: $e');
      // Fallback to popularity-based recommendations
      return _getPopularityBasedRecommendations(userId, limit);
    }
  }

  // Get user preferences based on their current habits
  Map<String, double> _getUserPreferences() {
    final preferences = <String, double>{};
    final categories = <String, int>{};
    final tags = <String, int>{};
    
    for (final habit in _habits) {
      // Category preference
      categories[habit.category] = (categories[habit.category] ?? 0) + 1;
      
      // Tag preferences
      for (final tag in habit.tags) {
        tags[tag] = (tags[tag] ?? 0) + 1;
      }
      
      // Difficulty preference (weighted by completion rate)
      final completionRate = habit.getConsistencyRate();
      if (completionRate > 0) {
        final difficultyKey = _getDifficultyLevel(habit.difficulty);
        preferences[difficultyKey] = (preferences[difficultyKey] ?? 0) + completionRate;
      }
    }
    
    // Normalize preferences
    final totalHabits = _habits.length;
    if (totalHabits > 0) {
      categories.forEach((category, count) {
        preferences['category_$category'] = count / totalHabits;
      });
      
      tags.forEach((tag, count) {
        preferences['tag_$tag'] = count / totalHabits;
      });
    }
    
    return preferences;
  }

  String _getDifficultyLevel(double difficulty) {
    if (difficulty <= 1.5) return 'easy';
    if (difficulty <= 3.0) return 'medium';
    return 'hard';
  }

  // Enhanced Collaborative Filtering: Find similar users and their habits, weighted by completion frequency, streaks, and recency
  Future<List<HabitModel>> _getCollaborativeRecommendations(String userId, List<HabitModel> availableHabits, {Set<String>? notInterested}) async {
    try {
      // Get all users' habits to find similar users
      final allUsersSnapshot = await _firestore.collection('habits').get();
      final allHabits = allUsersSnapshot.docs.map((doc) => HabitModel.fromMap(doc.data())).toList();
      
      // Group habits by user
      final userHabitsMap = <String, List<HabitModel>>{};
      for (final habit in allHabits) {
        if (habit.userId != userId) {
          userHabitsMap.putIfAbsent(habit.userId, () => []).add(habit);
        }
      }
      
      // Calculate similarity with other users (weighted by completion frequency and streaks)
      final userSimilarities = <String, double>{};
      final currentUserHabits = _habits.map((h) => h.id).toSet();
      final currentUserHabitFreq = {for (var h in _habits) h.id: h.completedDates.length};
      final currentUserHabitStreaks = {for (var h in _habits) h.id: h.streakCount};
      
      for (final entry in userHabitsMap.entries) {
        final otherUserId = entry.key;
        final otherUserHabits = entry.value;
        final otherHabitIds = otherUserHabits.map((h) => h.id).toSet();
        
        // Jaccard similarity
        final intersection = currentUserHabits.intersection(otherHabitIds).length;
        final union = currentUserHabits.union(otherHabitIds).length;
        double similarity = union > 0 ? intersection / union : 0.0;
        
        // Add frequency and streak similarity
        double freqScore = 0.0;
        double streakScore = 0.0;
        for (final h in otherUserHabits) {
          if (currentUserHabits.contains(h.id)) {
            final freqDiff = (currentUserHabitFreq[h.id] ?? 0) - h.completedDates.length;
            freqScore += 1.0 / (1.0 + freqDiff.abs());
            final streakDiff = (currentUserHabitStreaks[h.id] ?? 0) - h.streakCount;
            streakScore += 1.0 / (1.0 + streakDiff.abs());
          }
        }
        similarity += 0.5 * freqScore + 0.5 * streakScore;
        userSimilarities[otherUserId] = similarity;
      }
      
      // Get top similar users
      final sortedUsers = userSimilarities.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      // Get habits from similar users, weighted by recency and frequency
      final recommendedHabits = <String, double>{};
      final now = DateTime.now();
      for (final entry in sortedUsers.take(10)) {
        final similarUserId = entry.key;
        final similarUserHabits = userHabitsMap[similarUserId] ?? [];
        for (final habit in similarUserHabits) {
          if (!currentUserHabits.contains(habit.id) && (notInterested == null || !notInterested.contains(habit.id))) {
            // Score: frequency + streak + recency
            double score = habit.completedDates.length * 1.0 + habit.streakCount * 1.0;
            if (habit.completedDates.isNotEmpty) {
              final lastCompleted = habit.completedDates.reduce((a, b) => a.isAfter(b) ? a : b);
              final daysAgo = now.difference(lastCompleted).inDays;
              score += 10.0 / (1.0 + daysAgo); // More recent = higher score
            }
            recommendedHabits[habit.id] = (recommendedHabits[habit.id] ?? 0) + score;
          }
        }
      }
      // Convert to habit models
      final habitMap = {for (var h in availableHabits) h.id: h};
      return recommendedHabits.entries
        .map((e) => habitMap[e.key])
        .where((h) => h != null)
        .cast<HabitModel>()
        .toList();
    } catch (e) {
      print('Error in collaborative filtering: $e');
      return [];
    }
  }

  // Content-based filtering based on user preferences
  List<HabitModel> _getContentBasedRecommendations(List<HabitModel> availableHabits, Map<String, double> userPreferences) {
    final scoredHabits = <HabitModel, double>{};
    
    for (final habit in availableHabits) {
      double score = 0.0;
      
      // Category preference
      final categoryPref = userPreferences['category_${habit.category}'] ?? 0.0;
      score += categoryPref * 2.0; // Weight category preference heavily
      
      // Tag preferences
      for (final tag in habit.tags) {
        final tagPref = userPreferences['tag_$tag'] ?? 0.0;
        score += tagPref * 1.0;
      }
      
      // Difficulty preference
      final difficultyLevel = _getDifficultyLevel(habit.difficulty);
      final difficultyPref = userPreferences[difficultyLevel] ?? 0.0;
      score += difficultyPref * 1.5;
      
      // Time preference (prefer shorter habits if user has busy schedule)
      if (habit.estimatedTimeMinutes <= 15) {
        score += 0.5; // Bonus for quick habits
      }
      
      // Positive habits get slight preference
      if (habit.isPositive) {
        score += 0.3;
      }
      
      scoredHabits[habit] = score;
    }
    
    // Sort by score
    final sortedHabits = scoredHabits.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedHabits.map((e) => e.key).toList();
  }

  // Combine collaborative and content-based recommendations
  List<HabitModel> _combineRecommendations(
    List<HabitModel> collaborative,
    List<HabitModel> contentBased,
    List<HabitModel> availableHabits,
    Map<String, double> userPreferences
  ) {
    final combinedScores = <HabitModel, double>{};
    
    // Add collaborative filtering scores
    for (int i = 0; i < collaborative.length; i++) {
      final habit = collaborative[i];
      final score = (collaborative.length - i) / collaborative.length; // Higher rank = higher score
      combinedScores[habit] = (combinedScores[habit] ?? 0) + score * 0.4; // 40% weight
    }
    
    // Add content-based scores
    for (int i = 0; i < contentBased.length; i++) {
      final habit = contentBased[i];
      final score = (contentBased.length - i) / contentBased.length;
      combinedScores[habit] = (combinedScores[habit] ?? 0) + score * 0.6; // 60% weight
    }
    
    // Add diversity bonus (prefer different categories)
    final selectedCategories = <String>{};
    for (final entry in combinedScores.entries) {
      final habit = entry.key;
      if (!selectedCategories.contains(habit.category)) {
        combinedScores[habit] = entry.value + 0.2; // Diversity bonus
        selectedCategories.add(habit.category);
      }
    }
    
    // Sort by combined score
    final sortedHabits = combinedScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return sortedHabits.map((e) => e.key).toList();
  }

  // Fallback: Popularity-based recommendations
  List<HabitModel> _getPopularityBasedRecommendations(String userId, int limit) {
    final allHabits = PredefinedHabits.getAllHabits(userId);
    final userHabits = _habits.map((h) => h.id).toSet();
    
    // Filter out user's current habits and sort by points (popularity proxy)
    return allHabits
      .where((h) => !userHabits.contains(h.id))
      .toList()
      ..sort((a, b) => b.pointsPerCompletion.compareTo(a.pointsPerCompletion));
  }

  Map<String, dynamic> generateInsights() {
    if (_habits.isEmpty) {
      return {
        'mostConsistent': null,
        'longestStreak': null,
        'totalCompletions': 0,
        'recommendedHabits': [],
        'categoryBreakdown': {},
        'weeklyProgress': {},
        'streakAnalysis': {},
      };
    }

    final sortedByConsistency = List<HabitModel>.from(_habits)
      ..sort(
          (a, b) => b.getConsistencyRate().compareTo(a.getConsistencyRate()));

    final sortedByStreak = List<HabitModel>.from(_habits)
      ..sort((a, b) => b.streakCount.compareTo(a.streakCount));

    int totalCompletions = 0;
    for (var habit in _habits) {
      totalCompletions += habit.getCompletionsInCurrentMonth();
    }

    // Category breakdown
    final categoryBreakdown = <String, int>{};
    for (final habit in _habits) {
      categoryBreakdown[habit.category] = (categoryBreakdown[habit.category] ?? 0) + 1;
    }

    // Weekly progress
    final weeklyProgress = <String, int>{};
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i));
      final dateKey = '${date.year}-${date.month}-${date.day}';
      int dayCompletions = 0;
      
      for (final habit in _habits) {
        if (habit.isCompletedToday()) {
          dayCompletions++;
        }
      }
      weeklyProgress[dateKey] = dayCompletions;
    }

    // Streak analysis
    final streakAnalysis = <String, dynamic>{
      'currentStreaks': _habits.where((h) => h.streakCount > 0).length,
      'longestCurrentStreak': sortedByStreak.isNotEmpty ? sortedByStreak.first.streakCount : 0,
      'averageStreak': _habits.fold(0, (sum, h) => sum + h.streakCount) / _habits.length,
    };

    return {
      'mostConsistent':
          sortedByConsistency.isNotEmpty ? sortedByConsistency.first : null,
      'longestStreak': sortedByStreak.isNotEmpty ? sortedByStreak.first : null,
      'totalCompletions': totalCompletions,
      'categoryBreakdown': categoryBreakdown,
      'weeklyProgress': weeklyProgress,
      'streakAnalysis': streakAnalysis,
    };
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!loading) {
      notifyListeners();
    }
  }

  void _setError(String? errorMessage) {
    _error = errorMessage;
    notifyListeners(); // UI should check if (mounted) after async calls
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
