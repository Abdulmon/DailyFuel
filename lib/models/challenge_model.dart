

import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeModel {
  final String id;
  final String title;
  final String description;
  final String category;
  final DateTime startDate;
  final DateTime endDate;
  final int targetCompletions;
  final int currentCompletions;
  final List<String> participants;
  final List<String> habitIds;
  final int pointsReward;
  final String createdBy;
  final bool isActive;
  final String difficulty; // 'easy', 'medium', 'hard'
  final String imageUrl;
  final Map<String, int> leaderboard; // userId -> points
  final Map<String, DateTime> completionDates; // userId -> completion date
  final Map<String, List<String>>? dailyCompletions; // date -> list of habit IDs completed that day
  final String status; // 'draft', 'active', 'completed'
  final String? organizationId;
  final DateTime createdAt;

  ChallengeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.startDate,
    required this.endDate,
    required this.targetCompletions,
    this.currentCompletions = 0,
    this.participants = const [],
    required this.habitIds,
    required this.pointsReward,
    required this.createdBy,
    this.isActive = true,
    required this.difficulty,
    this.imageUrl = '',
    this.leaderboard = const {},
    this.completionDates = const {},
    this.dailyCompletions,
    this.status = 'active',
    this.organizationId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ChallengeModel.fromMap(Map<String, dynamic> map) {
    // Parse completion dates
    Map<String, DateTime> completionDates = {};
    if (map['completionDates'] != null) {
      final datesMap = map['completionDates'] as Map<String, dynamic>;
      datesMap.forEach((key, value) {
        if (value is Timestamp) {
          completionDates[key] = value.toDate();
        }
      });
    }
    
    // Parse daily completions
    Map<String, List<String>> dailyCompletions = {};
    if (map['dailyCompletions'] != null) {
      final dailyMap = map['dailyCompletions'] as Map<String, dynamic>;
      dailyMap.forEach((key, value) {
        if (value is List) {
          dailyCompletions[key] = List<String>.from(value);
        }
      });
    }
    
    return ChallengeModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      startDate: map['startDate']?.toDate() ?? DateTime.now(),
      endDate: map['endDate']?.toDate() ?? DateTime.now(),
      targetCompletions: map['targetCompletions'] ?? 0,
      currentCompletions: map['currentCompletions'] ?? 0,
      participants: List<String>.from(map['participants'] ?? []),
      habitIds: List<String>.from(map['habitIds'] ?? []),
      pointsReward: map['pointsReward'] ?? 0,
      createdBy: map['createdBy'] ?? '',
      isActive: map['isActive'] ?? true,
      difficulty: map['difficulty'] ?? 'medium',
      imageUrl: map['imageUrl'] ?? '',
      leaderboard: Map<String, int>.from(map['leaderboard'] ?? {}),
      completionDates: completionDates,
      dailyCompletions: dailyCompletions.isNotEmpty ? dailyCompletions : null,
      status: map['status'] ?? 'active',
      organizationId: map['organizationId'],
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    // Convert completion dates to Timestamps
    Map<String, dynamic> completionDatesMap = {};
    completionDates.forEach((key, value) {
      completionDatesMap[key] = Timestamp.fromDate(value);
    });
    
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'startDate': startDate,
      'endDate': endDate,
      'targetCompletions': targetCompletions,
      'currentCompletions': currentCompletions,
      'participants': participants,
      'habitIds': habitIds,
      'pointsReward': pointsReward,
      'createdBy': createdBy,
      'isActive': isActive,
      'difficulty': difficulty,
      'imageUrl': imageUrl,
      'leaderboard': leaderboard,
      'completionDates': completionDatesMap,
      'dailyCompletions': dailyCompletions,
      'status': status,
      'organizationId': organizationId,
      'createdAt': createdAt,
    };
  }

  bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startDate) && now.isBefore(endDate);
  }

  bool get isCompleted {
    return currentCompletions >= targetCompletions;
  }

  double get progressPercentage {
    if (targetCompletions == 0) return 0.0;
    return (currentCompletions / targetCompletions).clamp(0.0, 1.0);
  }

  int get daysRemaining {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }

  ChallengeModel copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    int? targetCompletions,
    int? currentCompletions,
    List<String>? participants,
    List<String>? habitIds,
    int? pointsReward,
    String? createdBy,
    bool? isActive,
    String? difficulty,
    String? imageUrl,
    Map<String, int>? leaderboard,
    Map<String, DateTime>? completionDates,
    Map<String, List<String>>? dailyCompletions,
    String? status,
    String? organizationId,
    DateTime? createdAt,
  }) {
    return ChallengeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      targetCompletions: targetCompletions ?? this.targetCompletions,
      currentCompletions: currentCompletions ?? this.currentCompletions,
      participants: participants ?? this.participants,
      habitIds: habitIds ?? this.habitIds,
      pointsReward: pointsReward ?? this.pointsReward,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
      difficulty: difficulty ?? this.difficulty,
      imageUrl: imageUrl ?? this.imageUrl,
      leaderboard: leaderboard ?? this.leaderboard,
      completionDates: completionDates ?? this.completionDates,
      dailyCompletions: dailyCompletions ?? this.dailyCompletions,
      status: status ?? this.status,
      organizationId: organizationId ?? this.organizationId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PredefinedChallenges {
  static List<ChallengeModel> getChallenges() {
    final now = DateTime.now();
    return [
      ChallengeModel(
        id: 'eco_warrior_week',
        title: 'Eco Warrior Week',
        description: 'Complete environmental habits for 7 days straight',
        category: 'Environmental',
        startDate: now,
        endDate: now.add(Duration(days: 7)),
        targetCompletions: 7,
        habitIds: ['recycle_daily', 'save_water', 'energy_conservation'],
        pointsReward: 100,
        createdBy: 'system',
        difficulty: 'medium',
      ),
      ChallengeModel(
        id: 'health_kick_month',
        title: 'Health Kick Month',
        description: 'Focus on health and wellness habits for 30 days',
        category: 'Health',
        startDate: now,
        endDate: now.add(Duration(days: 30)),
        targetCompletions: 20,
        habitIds: ['exercise_daily', 'drink_water', 'get_sleep'],
        pointsReward: 500,
        createdBy: 'system',
        difficulty: 'hard',
      ),
      ChallengeModel(
        id: 'mindful_monday',
        title: 'Mindful Monday',
        description: 'Start your week with mindfulness and meditation',
        category: 'Personal Development',
        startDate: now,
        endDate: now.add(Duration(days: 1)),
        targetCompletions: 1,
        habitIds: ['meditation', 'practice_gratitude'],
        pointsReward: 50,
        createdBy: 'system',
        difficulty: 'easy',
      ),
      ChallengeModel(
        id: 'plastic_free_challenge',
        title: 'Plastic Free Challenge',
        description: 'Avoid single-use plastics for 14 days',
        category: 'Environmental',
        startDate: now,
        endDate: now.add(Duration(days: 14)),
        targetCompletions: 14,
        habitIds: ['use_reusable_bag', 'avoid_junk_food'],
        pointsReward: 200,
        createdBy: 'system',
        difficulty: 'medium',
      ),
      ChallengeModel(
        id: 'step_challenge',
        title: '10K Steps Challenge',
        description: 'Walk 10,000 steps daily for a week',
        category: 'Health',
        startDate: now,
        endDate: now.add(Duration(days: 7)),
        targetCompletions: 7,
        habitIds: ['walk_10000_steps'],
        pointsReward: 150,
        createdBy: 'system',
        difficulty: 'medium',
      ),
    ];
  }
} 