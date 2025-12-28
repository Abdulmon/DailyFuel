class UserModel {
  final String id;
  final String email;
  final String name;
  final String? profileImageUrl;
  final bool isOrganization;
  final int points;
  final List<String> joinedEvents;
  final List<String> trackedHabits;
  final List<PointHistoryEntry> pointHistory;
  
  // Personalization fields
  final List<String>? interests;
  final List<String>? goals;
  final String? experienceLevel;
  final String? preferredContentType;
  final int? dailyGoalMinutes;
  final bool? enableNotifications;
  final bool? enableReminders;
  final bool? enableProgressSharing;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.profileImageUrl,
    this.isOrganization = false,
    this.points = 0,
    this.joinedEvents = const [],
    this.trackedHabits = const [],
    this.pointHistory = const [],
    this.interests,
    this.goals,
    this.experienceLevel,
    this.preferredContentType,
    this.dailyGoalMinutes,
    this.enableNotifications,
    this.enableReminders,
    this.enableProgressSharing,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      profileImageUrl: map['profileImageUrl'],
      isOrganization: map['isOrganization'] ?? false,
      points: map['points'] ?? 0,
      joinedEvents: List<String>.from(map['joinedEvents'] ?? []),
      trackedHabits: List<String>.from(map['trackedHabits'] ?? []),
      pointHistory: (map['pointHistory'] as List<dynamic>?)?.map((e) => PointHistoryEntry.fromMap(e)).toList() ?? [],
      interests: List<String>.from(map['interests'] ?? []),
      goals: List<String>.from(map['goals'] ?? []),
      experienceLevel: map['experienceLevel'],
      preferredContentType: map['preferredContentType'],
      dailyGoalMinutes: map['dailyGoalMinutes'],
      enableNotifications: map['enableNotifications'],
      enableReminders: map['enableReminders'],
      enableProgressSharing: map['enableProgressSharing'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'profileImageUrl': profileImageUrl,
      'isOrganization': isOrganization,
      'points': points,
      'joinedEvents': joinedEvents,
      'trackedHabits': trackedHabits,
      'pointHistory': pointHistory.map((e) => e.toMap()).toList(),
      'interests': interests,
      'goals': goals,
      'experienceLevel': experienceLevel,
      'preferredContentType': preferredContentType,
      'dailyGoalMinutes': dailyGoalMinutes,
      'enableNotifications': enableNotifications,
      'enableReminders': enableReminders,
      'enableProgressSharing': enableProgressSharing,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? profileImageUrl,
    bool? isOrganization,
    int? points,
    List<String>? joinedEvents,
    List<String>? trackedHabits,
    List<PointHistoryEntry>? pointHistory,
    List<String>? interests,
    List<String>? goals,
    String? experienceLevel,
    String? preferredContentType,
    int? dailyGoalMinutes,
    bool? enableNotifications,
    bool? enableReminders,
    bool? enableProgressSharing,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isOrganization: isOrganization ?? this.isOrganization,
      points: points ?? this.points,
      joinedEvents: joinedEvents ?? this.joinedEvents,
      trackedHabits: trackedHabits ?? this.trackedHabits,
      pointHistory: pointHistory ?? this.pointHistory,
      interests: interests ?? this.interests,
      goals: goals ?? this.goals,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      preferredContentType: preferredContentType ?? this.preferredContentType,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      enableReminders: enableReminders ?? this.enableReminders,
      enableProgressSharing: enableProgressSharing ?? this.enableProgressSharing,
    );
  }
}

class PointHistoryEntry {
  final int points;
  final String reason;
  final DateTime date;

  PointHistoryEntry({
    required this.points,
    required this.reason,
    required this.date,
  });

  factory PointHistoryEntry.fromMap(Map<String, dynamic> map) {
    return PointHistoryEntry(
      points: map['points'] ?? 0,
      reason: map['reason'] ?? '',
      date: map['date']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'points': points,
      'reason': reason,
      'date': date,
    };
  }
}