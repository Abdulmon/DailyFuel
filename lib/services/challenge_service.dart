import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/models/challenge_model.dart';
import 'package:dailyfuel_fyp/services/habit_service.dart'; // Added import for HabitService

class ChallengeService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<ChallengeModel> _challenges = [];
  List<ChallengeModel> _userChallenges = [];
  List<ChallengeModel> _organizationChallenges = [];
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;

  List<ChallengeModel> get challenges => _challenges;
  List<ChallengeModel> get userChallenges => _userChallenges;
  List<ChallengeModel> get organizationChallenges => _organizationChallenges;
  bool get isLoading => _isLoading;
  String? get error => _error;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> loadAllChallenges() async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('challenges')
          .where('isActive', isEqualTo: true)
          .get();

      // Sort in memory instead of using Firestore orderBy
      final challenges = snapshot.docs
          .map((doc) => ChallengeModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();
      
      // Sort by startDate descending
      challenges.sort((a, b) => b.startDate.compareTo(a.startDate));
      _challenges = challenges;

      _setError(null);
    } catch (e) {
      _setError("Failed to load challenges: $e");
      _challenges = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadUserChallenges(String userId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('challenges')
          .where('participants', arrayContains: userId)
          .get();

      // Sort in memory instead of using Firestore orderBy
      final challenges = snapshot.docs
          .map((doc) => ChallengeModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();
      
      // Sort by endDate descending
      challenges.sort((a, b) => b.endDate.compareTo(a.endDate));
      _userChallenges = challenges;

      // Check for expired challenges after loading
      await checkAndHandleExpiredChallenges(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to load user challenges: $e");
      _userChallenges = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadOrganizationChallenges(String organizationId) async {
    _setLoading(true);
    try {
      final snapshot = await _firestore
          .collection('challenges')
          .where('organizationId', isEqualTo: organizationId)
          .get();

      // Sort in memory instead of using Firestore orderBy
      final challenges = snapshot.docs
          .map((doc) => ChallengeModel.fromMap(doc.data()).copyWith(id: doc.id))
          .toList();
      
      // Sort by createdAt descending
      challenges.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _organizationChallenges = challenges;

      // Check and update challenge status based on end dates
      await _updateChallengeStatuses(challenges);

      _setError(null);
    } catch (e) {
      _setError("Failed to load organization challenges: $e");
      _organizationChallenges = [];
    } finally {
      _setLoading(false);
    }
  }

  /// Update challenge statuses based on end dates
  Future<void> _updateChallengeStatuses(List<ChallengeModel> challenges) async {
    final now = DateTime.now();
    
    for (final challenge in challenges) {
      // Only update if the challenge is currently active but has ended
      if (challenge.isActive && challenge.endDate.isBefore(now)) {
        try {
          await _firestore.collection('challenges').doc(challenge.id).update({
            'isActive': false,
            'status': 'expired',
          });
          print('Updated challenge "${challenge.title}" to inactive (expired)');
        } catch (e) {
          print('Error updating challenge status: $e');
        }
      }
    }
  }

  Future<void> joinChallenge(String challengeId, String userId) async {
    _setLoading(true);
    try {
      final challengeRef = _firestore.collection('challenges').doc(challengeId);
      
      await _firestore.runTransaction((transaction) async {
        final challengeDoc = await transaction.get(challengeRef);
        if (!challengeDoc.exists) {
          throw Exception('Challenge not found');
        }

        final challenge = ChallengeModel.fromMap(challengeDoc.data()!);
        final participants = List<String>.from(challenge.participants);
        
        if (participants.contains(userId)) {
          throw Exception('Already joined this challenge');
        }

        participants.add(userId);
        final updatedChallenge = challenge.copyWith(participants: participants);
        
        transaction.update(challengeRef, updatedChallenge.toMap());
      });

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to join challenge: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> leaveChallenge(String challengeId, String userId) async {
    _setLoading(true);
    try {
      final challengeRef = _firestore.collection('challenges').doc(challengeId);
      
      await _firestore.runTransaction((transaction) async {
        final challengeDoc = await transaction.get(challengeRef);
        if (!challengeDoc.exists) {
          throw Exception('Challenge not found');
        }

        final challenge = ChallengeModel.fromMap(challengeDoc.data()!);
        final participants = List<String>.from(challenge.participants);
        final leaderboard = Map<String, int>.from(challenge.leaderboard);
        
        if (!participants.contains(userId)) {
          throw Exception('Not participating in this challenge');
        }

        // Remove user from participants
        participants.remove(userId);
        
        // Reset user's progress to 0
        leaderboard.remove(userId);
        
        final updatedChallenge = challenge.copyWith(
          participants: participants,
          leaderboard: leaderboard,
        );
        
        transaction.update(challengeRef, updatedChallenge.toMap());
      });

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to leave challenge: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateChallengeProgress(String challengeId, String userId, int progress) async {
    _setLoading(true);
    try {
      final challengeRef = _firestore.collection('challenges').doc(challengeId);
      
      await _firestore.runTransaction((transaction) async {
        final challengeDoc = await transaction.get(challengeRef);
        if (!challengeDoc.exists) {
          throw Exception('Challenge not found');
        }

        final challenge = ChallengeModel.fromMap(challengeDoc.data()!);
        final leaderboard = Map<String, int>.from(challenge.leaderboard);
        leaderboard[userId] = progress;
        
        final updatedChallenge = challenge.copyWith(
          currentCompletions: challenge.currentCompletions + 1,
          leaderboard: leaderboard,
        );
        
        transaction.update(challengeRef, updatedChallenge.toMap());
      });

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to update challenge progress: $e");
    } finally {
      _setLoading(false);
    }
  }

    /// Automatically update challenge progress when a habit is completed
  /// This method should be called from the habit service when a habit is completed
  Future<void> onHabitCompleted(String userId, String habitId) async {
    _setLoading(true);
    try {
      print('onHabitCompleted called for user: $userId, habit: $habitId');
      
      String? challengeId;
      
      // Check if this is a challenge habit (format: challenge_${challengeId})
      if (habitId.startsWith('challenge_')) {
        final parts = habitId.split('_');
        if (parts.length >= 2) {
          challengeId = parts[1]; // Get the part after 'challenge_'
        }
        print('Original habit ID: $habitId');
        print('Split parts: $parts');
        print('Extracted challenge ID from habit ID: $challengeId');
      } else {
        // Try to find challenge ID from habit tags (for Firestore-generated IDs)
        print('Looking for challenge ID in habit tags for habit: $habitId');
        // We'll need to get the habit data to check its tags
        // For now, let's skip this and focus on the direct ID approach
        print('Skipping Firestore-generated habit ID for now');
        _setLoading(false);
        return;
      }
      
      if (challengeId != null) {
        // Check if user already completed this habit today
        final today = DateTime.now();
        final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
        
        // Find the specific challenge
        print('Looking for challenge with ID: $challengeId');
        final challenge = getChallengeById(challengeId);
        print('Found challenge: ${challenge?.title}');
        print('Challenge participants: ${challenge?.participants}');
        print('User ID: $userId');
        print('User participating: ${challenge?.participants.contains(userId)}');
        print('Challenge ongoing: ${challenge?.isOngoing}');
        
        if (challenge != null && challenge.participants.contains(userId) && challenge.isOngoing) {
          // Check if user already completed this habit today
          final dailyCompletions = Map<String, List<String>>.from(challenge.dailyCompletions ?? {});
          final todayCompletions = dailyCompletions[todayKey] ?? [];
          
          if (todayCompletions.contains(habitId)) {
            print('User already completed this habit today: $habitId');
            _setLoading(false);
            return;
          }
          
          print('Found challenge: ${challenge.title}');
          print('Current leaderboard: ${challenge.leaderboard}');
          
          final challengeRef = _firestore.collection('challenges').doc(challengeId);
          
          await _firestore.runTransaction((transaction) async {
            final challengeDoc = await transaction.get(challengeRef);
            if (!challengeDoc.exists) {
              print('Challenge document not found in Firestore');
              return;
            }

            final currentChallenge = ChallengeModel.fromMap(challengeDoc.data()!);
            final leaderboard = Map<String, int>.from(currentChallenge.leaderboard);
            final dailyCompletions = Map<String, List<String>>.from(currentChallenge.dailyCompletions ?? {});
            
            // Add today's completion
            final todayCompletions = List<String>.from(dailyCompletions[todayKey] ?? []);
            todayCompletions.add(habitId);
            dailyCompletions[todayKey] = todayCompletions;
            
            // Increment user's progress
            final currentProgress = leaderboard[userId] ?? 0;
            final newProgress = currentProgress + 1;
            leaderboard[userId] = newProgress;
            print('Updated progress for user $userId: $currentProgress -> $newProgress');
            print('New leaderboard: $leaderboard');
            
            // Check if challenge is completed and record completion date
            final completionDates = Map<String, DateTime>.from(currentChallenge.completionDates);
            if (newProgress >= currentChallenge.targetCompletions && !completionDates.containsKey(userId)) {
              completionDates[userId] = DateTime.now();
              print('Challenge completed by user $userId at ${completionDates[userId]}');
            }
            
            final updatedChallenge = currentChallenge.copyWith(
              leaderboard: leaderboard,
              completionDates: completionDates,
              dailyCompletions: dailyCompletions,
            );
            
            transaction.update(challengeRef, updatedChallenge.toMap());
            print('Transaction completed successfully');
          });
        } else {
          print('Challenge not found or user not participating: $challengeId');
          print('Challenge: $challenge');
          print('User participating: ${challenge?.participants.contains(userId)}');
          print('Challenge ongoing: ${challenge?.isOngoing}');
        }
      }

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      print('Error in onHabitCompleted: $e');
      _setError("Failed to update challenge progress: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// This method should be called from the habit service when a habit is unmarked
  Future<void> onHabitUnmarked(String userId, String habitId) async {
    if (_isDisposed) return;
    
    _setLoading(true);
    try {
      print('onHabitUnmarked called for user: $userId, habit: $habitId');
      
      String? challengeId;
      
      // Check if this is a challenge habit (format: challenge_${challengeId})
      if (habitId.startsWith('challenge_')) {
        final parts = habitId.split('_');
        if (parts.length >= 2) {
          challengeId = parts[1]; // Get the part after 'challenge_'
        }
        print('Original habit ID: $habitId');
        print('Split parts: $parts');
        print('Extracted challenge ID from habit ID: $challengeId');
      } else {
        print('Not a challenge habit, skipping');
        _setLoading(false);
        return;
      }
      
      if (challengeId != null) {
        // Check if user completed this habit today
        final today = DateTime.now();
        final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
        
        // Find the specific challenge
        print('Looking for challenge with ID: $challengeId');
        final challenge = getChallengeById(challengeId);
        
        if (challenge != null && challenge.participants.contains(userId) && challenge.isOngoing) {
          final dailyCompletions = Map<String, List<String>>.from(challenge.dailyCompletions ?? {});
          final todayCompletions = dailyCompletions[todayKey] ?? [];
          
          if (todayCompletions.contains(habitId)) {
            print('Removing today\'s completion for habit: $habitId');
            
            final challengeRef = _firestore.collection('challenges').doc(challengeId);
            
            await _firestore.runTransaction((transaction) async {
              final challengeDoc = await transaction.get(challengeRef);
              if (!challengeDoc.exists) {
                print('Challenge document not found in Firestore');
                return;
              }

              final currentChallenge = ChallengeModel.fromMap(challengeDoc.data()!);
              final leaderboard = Map<String, int>.from(currentChallenge.leaderboard);
              final dailyCompletions = Map<String, List<String>>.from(currentChallenge.dailyCompletions ?? {});
              
              // Remove today's completion
              final todayCompletions = List<String>.from(dailyCompletions[todayKey] ?? []);
              todayCompletions.remove(habitId);
              dailyCompletions[todayKey] = todayCompletions;
              
              // Decrement user's progress
              final currentProgress = leaderboard[userId] ?? 0;
              final newProgress = (currentProgress - 1).clamp(0, currentProgress);
              leaderboard[userId] = newProgress;
              print('Updated progress for user $userId: $currentProgress -> $newProgress');
              
              final updatedChallenge = currentChallenge.copyWith(
                leaderboard: leaderboard,
                dailyCompletions: dailyCompletions,
              );
              
              transaction.update(challengeRef, updatedChallenge.toMap());
              print('Transaction completed successfully');
            });
          } else {
            print('Habit was not completed today, nothing to remove');
          }
        }
      }

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      print('Error in onHabitUnmarked: $e');
      _setError("Failed to update challenge progress: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Check if any challenges are completed and award points
  Future<void> checkAndAwardChallengeCompletion(String userId) async {
    _setLoading(true);
    try {
      final now = DateTime.now();
      
      // Check for challenges completed by reaching target
      final completedChallenges = _userChallenges.where((challenge) => 
        challenge.participants.contains(userId) &&
        challenge.isOngoing &&
        (challenge.leaderboard[userId] ?? 0) >= challenge.targetCompletions
      ).toList();

      for (final challenge in completedChallenges) {
        // Award points to the user for completing the challenge
        await awardChallengeCompletionPoints(userId, challenge);
        
        // Don't mark the challenge as inactive - let other participants continue
        // Only update the completion date for this specific user
        final challengeRef = _firestore.collection('challenges').doc(challenge.id);
        final completionDates = Map<String, DateTime>.from(challenge.completionDates);
        completionDates[userId] = DateTime.now();
        
        await challengeRef.update({
          'completionDates': completionDates.map((key, value) => MapEntry(key, Timestamp.fromDate(value))),
        });
      }

      // Check for expired challenges (duration-based completion)
      await checkAndHandleExpiredChallenges(userId);

      // Refresh challenges
      await loadAllChallenges();
      await loadUserChallenges(userId);

      _setError(null);
    } catch (e) {
      _setError("Failed to check challenge completion: $e");
    } finally {
      _setLoading(false);
    }
  }

  /// Check for expired challenges and handle them
  Future<void> checkAndHandleExpiredChallenges(String userId) async {
    try {
      final now = DateTime.now();
      final expiredChallenges = _userChallenges.where((challenge) => 
        challenge.participants.contains(userId) &&
        challenge.isOngoing &&
        challenge.endDate.isBefore(now)
      ).toList();

      for (final challenge in expiredChallenges) {
        final userProgress = challenge.leaderboard[userId] ?? 0;
        
        if (userProgress >= challenge.targetCompletions) {
          // User completed the challenge before it expired - award points
          await awardChallengeCompletionPoints(userId, challenge);
          print('Challenge "${challenge.title}" completed by user $userId before expiration');
        } else {
          // User failed the challenge - record failure
          await handleFailedChallenge(userId, challenge);
          print('Challenge "${challenge.title}" failed by user $userId (${userProgress}/${challenge.targetCompletions})');
          // Remove the challenge habit from the user's habit list
          try {
            // Use Provider to get HabitService if possible
            // This block assumes you have access to a BuildContext, otherwise you may need to refactor
            // If not, fallback to direct Firestore deletion
            final habitId = 'challenge_${challenge.id}';
            final habitService = HabitService();
            await habitService.deleteHabit(habitId, userId);
            print('Removed challenge habit $habitId for failed challenge.');
          } catch (e) {
            print('Error removing challenge habit for failed challenge: $e');
          }
        }
        
        // Only mark challenge as inactive if it's actually expired (end date passed)
        // This allows other participants to continue until the actual end date
        final challengeRef = _firestore.collection('challenges').doc(challenge.id);
        final completionDates = Map<String, DateTime>.from(challenge.completionDates);
        
        if (userProgress >= challenge.targetCompletions) {
          completionDates[userId] = DateTime.now();
        }
        
        await challengeRef.update({
          'completionDates': completionDates.map((key, value) => MapEntry(key, Timestamp.fromDate(value))),
          // Only mark as inactive if the end date has actually passed
          'isActive': challenge.endDate.isAfter(now),
          'status': challenge.endDate.isAfter(now) ? 'active' : 'expired',
        });
      }
    } catch (e) {
      print('Error handling expired challenges: $e');
    }
  }

  /// Handle a failed challenge for a user
  Future<void> handleFailedChallenge(String userId, ChallengeModel challenge) async {
    try {
      // Add to user's failed challenge history
      final failureRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('challengeFailures')
          .doc();
      
      await failureRef.set({
        'challengeId': challenge.id,
        'challengeTitle': challenge.title,
        'targetCompletions': challenge.targetCompletions,
        'actualCompletions': challenge.leaderboard[userId] ?? 0,
        'failedAt': DateTime.now(),
        'category': challenge.category,
        'pointsReward': challenge.pointsReward,
      });
    } catch (e) {
      print('Error recording challenge failure: $e');
    }
  }

  /// Award points to a user for completing a challenge
  Future<void> awardChallengeCompletionPoints(String userId, ChallengeModel challenge) async {
    try {
      // Update user's points in Firestore
      final userRef = _firestore.collection('users').doc(userId);
      await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        if (userDoc.exists) {
          final currentPoints = userDoc.data()!['points'] ?? 0;
          final newPoints = currentPoints + challenge.pointsReward;
          transaction.update(userRef, {'points': newPoints});
          
          // Add to user's challenge completion history
          final completionRef = _firestore
              .collection('users')
              .doc(userId)
              .collection('challengeCompletions')
              .doc();
          
          transaction.set(completionRef, {
            'challengeId': challenge.id,
            'challengeTitle': challenge.title,
            'pointsAwarded': challenge.pointsReward,
            'completedAt': DateTime.now(),
            'category': challenge.category,
          });
        }
      });
    } catch (e) {
      print('Error awarding challenge completion points: $e');
    }
  }

  Future<void> createChallenge(ChallengeModel challenge) async {
    _setLoading(true);
    try {
      final docRef = await _firestore.collection('challenges').add(challenge.toMap());
      final newChallenge = challenge.copyWith(id: docRef.id);
      
      // Update the challenge with its own ID as the habit ID
      final updatedChallenge = newChallenge.copyWith(habitIds: [docRef.id]);
      await _firestore.collection('challenges').doc(docRef.id).update(updatedChallenge.toMap());

      // Refresh all challenge lists to ensure consistency
      await loadAllChallenges();
      if (challenge.organizationId != null) {
        await loadOrganizationChallenges(challenge.organizationId!);
      }
      
      _setError(null);
    } catch (e) {
      _setError("Failed to create challenge: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateChallenge(ChallengeModel challenge) async {
    _setLoading(true);
    try {
      await _firestore.collection('challenges').doc(challenge.id).update(challenge.toMap());

      // Refresh all challenge lists to ensure consistency
      await loadAllChallenges();
      if (challenge.organizationId != null) {
        await loadOrganizationChallenges(challenge.organizationId!);
      }
      // Refresh user challenges if the user is a participant
      if (challenge.participants.isNotEmpty) {
        for (final userId in challenge.participants) {
          await loadUserChallenges(userId);
          break; // Only need to refresh once
        }
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to update challenge: $e");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteChallenge(String challengeId) async {
    _setLoading(true);
    try {
      await _firestore.collection('challenges').doc(challengeId).delete();
      // Refresh all challenge lists to ensure consistency
      await loadAllChallenges();
      // Note: We can't refresh organization challenges here without knowing the organizationId
      // This will be handled when the user navigates back to the management screen

      _setError(null);
    } catch (e) {
      _setError("Failed to delete challenge: $e");
    } finally {
      _setLoading(false);
    }
  }

  List<ChallengeModel> getOngoingChallenges() {
    return _challenges.where((challenge) => challenge.isOngoing).toList();
  }

  List<ChallengeModel> getUpcomingChallenges() {
    final now = DateTime.now();
    return _challenges.where((challenge) => 
      challenge.startDate.isAfter(now) && challenge.isActive
    ).toList();
  }

  List<ChallengeModel> getCompletedChallenges() {
    final now = DateTime.now();
    return _challenges.where((challenge) => 
      challenge.endDate.isBefore(now) || challenge.isCompleted
    ).toList();
  }

  List<ChallengeModel> getChallengesByCategory(String category) {
    return _challenges.where((challenge) => challenge.category == category).toList();
  }

  List<ChallengeModel> getChallengesByDifficulty(String difficulty) {
    return _challenges.where((challenge) => challenge.difficulty == difficulty).toList();
  }

  ChallengeModel? getChallengeById(String challengeId) {
    print('getChallengeById called with: $challengeId');
    print('Available challenges: ${_challenges.map((c) => c.id).toList()}');
    print('User challenges: ${_userChallenges.map((c) => c.id).toList()}');
    print('Organization challenges: ${_organizationChallenges.map((c) => c.id).toList()}');
    
    // Search in all challenge lists
    try {
      final challenge = _challenges.firstWhere((c) => c.id == challengeId);
      print('Found challenge in _challenges: ${challenge.title}');
      return challenge;
    } catch (e) {
      print('Challenge not found in _challenges');
      try {
        final challenge = _userChallenges.firstWhere((c) => c.id == challengeId);
        print('Found challenge in _userChallenges: ${challenge.title}');
        return challenge;
      } catch (e) {
        print('Challenge not found in _userChallenges');
        try {
          final challenge = _organizationChallenges.firstWhere((c) => c.id == challengeId);
          print('Found challenge in _organizationChallenges: ${challenge.title}');
          return challenge;
        } catch (e) {
          print('Challenge not found in any list');
          return null;
        }
      }
    }
  }

  Map<String, dynamic> getLeaderboard(String challengeId) {
    print('Getting leaderboard for challenge: $challengeId');
    print('Available challenges: ${_challenges.map((c) => c.id).toList()}');
    print('User challenges: ${_userChallenges.map((c) => c.id).toList()}');
    print('Organization challenges: ${_organizationChallenges.map((c) => c.id).toList()}');
    
    // Search in all challenge lists
    ChallengeModel? challenge;
    try {
      challenge = _challenges.firstWhere((c) => c.id == challengeId);
      print('Found challenge in _challenges');
    } catch (e) {
      print('Challenge not found in _challenges, trying _userChallenges');
      try {
        challenge = _userChallenges.firstWhere((c) => c.id == challengeId);
        print('Found challenge in _userChallenges');
      } catch (e) {
        print('Challenge not found in _userChallenges, trying _organizationChallenges');
        try {
          challenge = _organizationChallenges.firstWhere((c) => c.id == challengeId);
          print('Found challenge in _organizationChallenges');
        } catch (e) {
          print('Challenge not found in any list');
          challenge = null;
        }
      }
    }
    
    if (challenge == null) {
      // Return empty leaderboard if challenge not found
      return {
        'challenge': null,
        'leaderboard': <MapEntry<String, int>>[],
        'userRank': 0,
      };
    }
    
    final leaderboard = challenge.leaderboard;
    
    // Sort by points (descending)
    final sortedEntries = leaderboard.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return {
      'challenge': challenge,
      'leaderboard': sortedEntries,
      'userRank': _getUserRank(sortedEntries, challenge.participants),
    };
  }

  int _getUserRank(List<MapEntry<String, int>> sortedEntries, List<String> participants) {
    // This would need to be implemented with actual user data
    // For now, return a placeholder
    return 0;
  }

  Map<String, dynamic> generateChallengeInsights(String userId) {
    final userChallenges = _userChallenges;
    
    if (userChallenges.isEmpty) {
      return {
        'totalChallenges': 0,
        'completedChallenges': 0,
        'ongoingChallenges': 0,
        'totalPointsEarned': 0,
        'favoriteCategory': null,
        'averageProgress': 0.0,
      };
    }

    final completedChallenges = userChallenges.where((c) => c.isCompleted).length;
    final ongoingChallenges = userChallenges.where((c) => c.isOngoing).length;
    
    int totalPointsEarned = 0;
    final categoryCount = <String, int>{};
    double totalProgress = 0.0;

    for (final challenge in userChallenges) {
      if (challenge.isCompleted) {
        totalPointsEarned += challenge.pointsReward;
      }
      
      categoryCount[challenge.category] = (categoryCount[challenge.category] ?? 0) + 1;
      totalProgress += challenge.progressPercentage;
    }

    String? favoriteCategory;
    if (categoryCount.isNotEmpty) {
      favoriteCategory = categoryCount.entries
          .reduce((a, b) => a.value > b.value ? a : b)
          .key;
    }

    final averageProgress = totalProgress / userChallenges.length;

    return {
      'totalChallenges': userChallenges.length,
      'completedChallenges': completedChallenges,
      'ongoingChallenges': ongoingChallenges,
      'totalPointsEarned': totalPointsEarned,
      'favoriteCategory': favoriteCategory,
      'averageProgress': averageProgress,
    };
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!loading) {
      notifyListeners();
    }
  }

  void _setError(String? errorMessage) {
    if (_isDisposed) return; // Don't update state if disposed
    
    _error = errorMessage;
    notifyListeners(); // UI should check if (mounted) after async calls
  }
} 