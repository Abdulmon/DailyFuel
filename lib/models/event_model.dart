class EventModel {
  final String id;
  final String name;
  final String description;
  final DateTime date;
  final String location;
  final String organizerId;
  final String organizerName;
  final String imageUrl;
  final List<ParticipantEntry> participants;
  final List<CommentModel> comments;
  final int maxParticipants;
  final EventCategory category;

  EventModel({
    required this.id,
    required this.name,
    required this.description,
    required this.date,
    required this.location,
    required this.organizerId,
    required this.organizerName,
    this.imageUrl = '',
    this.participants = const [],
    this.comments = const [],
    this.maxParticipants = 0, // 0 means unlimited
    required this.category,
  });

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      date: map['date']?.toDate() ?? DateTime.now(),
      location: map['location'] ?? '',
      organizerId: map['organizerId'] ?? '',
      organizerName: map['organizerName'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      participants: (map['participants'] as List<dynamic>?)?.map((e) => ParticipantEntry.fromMap(e)).toList() ?? [],
      comments: (map['comments'] as List<dynamic>?)
              ?.map((comment) => CommentModel.fromMap(comment))
              .toList() ??
          [],
      maxParticipants: map['maxParticipants'] ?? 0,
      category: EventCategory.values.firstWhere(
        (e) => e.toString() == 'EventCategory.${map['category']}',
        orElse: () => EventCategory.other,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'date': date,
      'location': location,
      'organizerId': organizerId,
      'organizerName': organizerName,
      'imageUrl': imageUrl,
      'participants': participants.map((e) => e.toMap()).toList(),
      'comments': comments.map((comment) => comment.toMap()).toList(),
      'maxParticipants': maxParticipants,
      'category': category.toString().split('.').last,
    };
  }

  bool get isFull => maxParticipants > 0 && participants.length >= maxParticipants;

  bool get isPast => date.isBefore(DateTime.now());

  EventModel copyWith({
    String? id,
    String? name,
    String? description,
    DateTime? date,
    String? location,
    String? organizerId,
    String? organizerName,
    String? imageUrl,
    List<ParticipantEntry>? participants,
    List<CommentModel>? comments,
    int? maxParticipants,
    EventCategory? category,
  }) {
    return EventModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      date: date ?? this.date,
      location: location ?? this.location,
      organizerId: organizerId ?? this.organizerId,
      organizerName: organizerName ?? this.organizerName,
      imageUrl: imageUrl ?? this.imageUrl,
      participants: participants ?? this.participants,
      comments: comments ?? this.comments,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      category: category ?? this.category,
    );
  }
}

class CommentModel {
  final String id;
  final String userId;
  final String userName;
  final String? profileImageUrl;
  final String content;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.profileImageUrl,
    required this.content,
    required this.createdAt,
  });

  factory CommentModel.fromMap(Map<String, dynamic> map) {
    return CommentModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      profileImageUrl: map['profileImageUrl'],
      content: map['content'] ?? '',
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'profileImageUrl': profileImageUrl,
      'content': content,
      'createdAt': createdAt,
    };
  }
}

class ParticipantEntry {
  final String uid;
  final String name;
  final String? profileImageUrl;

  ParticipantEntry({
    required this.uid,
    required this.name,
    this.profileImageUrl,
  });

  factory ParticipantEntry.fromMap(Map<String, dynamic> map) {
    return ParticipantEntry(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      profileImageUrl: map['profileImageUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'profileImageUrl': profileImageUrl,
    };
  }
}

enum EventCategory {
  cleanup,
  treePlanting,
  workshop,
  awareness,
  fundraiser,
  other,
}

class PredefinedEvents {
  static List<EventModel> getEvents() {
    final now = DateTime.now();
    return [
      EventModel(
        id: 'community_cleanup_weekend',
        name: 'Community Cleanup Weekend',
        description: 'Join us for a weekend of cleaning up our local parks and streets. Bring your friends and family for a day of environmental action!',
        date: now.add(Duration(days: 7)),
        location: 'Central Park, Downtown Area',
        organizerId: 'system',
        organizerName: 'Eco Community Initiative',
        category: EventCategory.cleanup,
        maxParticipants: 100,
        imageUrl: 'https://example.com/cleanup.jpg',
      ),
      EventModel(
        id: 'tree_planting_spring',
        name: 'Spring Tree Planting Festival',
        description: 'Help us plant 500 trees this spring! Learn about native species and their importance to our ecosystem.',
        date: now.add(Duration(days: 14)),
        location: 'Riverside Park',
        organizerId: 'system',
        organizerName: 'Green Earth Foundation',
        category: EventCategory.treePlanting,
        maxParticipants: 75,
        imageUrl: 'https://example.com/tree-planting.jpg',
      ),
      EventModel(
        id: 'sustainability_workshop',
        name: 'Sustainable Living Workshop',
        description: 'Learn practical tips for reducing your carbon footprint and living a more sustainable lifestyle.',
        date: now.add(Duration(days: 3)),
        location: 'Community Center, Room 201',
        organizerId: 'system',
        organizerName: 'Sustainable Living Institute',
        category: EventCategory.workshop,
        maxParticipants: 30,
        imageUrl: 'https://example.com/workshop.jpg',
      ),
      EventModel(
        id: 'climate_awareness_march',
        name: 'Climate Change Awareness March',
        description: 'Join thousands of people marching for climate action and environmental justice.',
        date: now.add(Duration(days: 21)),
        location: 'City Hall to Central Plaza',
        organizerId: 'system',
        organizerName: 'Climate Action Now',
        category: EventCategory.awareness,
        maxParticipants: 0, // Unlimited
        imageUrl: 'https://example.com/march.jpg',
      ),
      EventModel(
        id: 'eco_fundraiser_gala',
        name: 'Eco-Friendly Fundraiser Gala',
        description: 'An elegant evening to raise funds for environmental conservation projects. Dress code: Sustainable fashion encouraged.',
        date: now.add(Duration(days: 28)),
        location: 'Grand Hotel Ballroom',
        organizerId: 'system',
        organizerName: 'Environmental Conservation Society',
        category: EventCategory.fundraiser,
        maxParticipants: 200,
        imageUrl: 'https://example.com/gala.jpg',
      ),
      EventModel(
        id: 'beach_cleanup',
        name: 'Beach Cleanup Day',
        description: 'Help protect marine life by cleaning up our local beaches. All equipment provided.',
        date: now.add(Duration(days: 10)),
        location: 'Sunset Beach',
        organizerId: 'system',
        organizerName: 'Ocean Conservation Group',
        category: EventCategory.cleanup,
        maxParticipants: 50,
        imageUrl: 'https://example.com/beach-cleanup.jpg',
      ),
      EventModel(
        id: 'recycling_workshop',
        name: 'Advanced Recycling Workshop',
        description: 'Learn about advanced recycling techniques and how to properly sort different types of waste.',
        date: now.add(Duration(days: 5)),
        location: 'Recycling Center',
        organizerId: 'system',
        organizerName: 'Waste Management Department',
        category: EventCategory.workshop,
        maxParticipants: 25,
        imageUrl: 'https://example.com/recycling.jpg',
      ),
      EventModel(
        id: 'wildlife_conservation_talk',
        name: 'Wildlife Conservation Talk',
        description: 'Expert presentation on local wildlife conservation efforts and how you can help.',
        date: now.add(Duration(days: 12)),
        location: 'Natural History Museum',
        organizerId: 'system',
        organizerName: 'Wildlife Conservation Society',
        category: EventCategory.awareness,
        maxParticipants: 80,
        imageUrl: 'https://example.com/wildlife.jpg',
      ),
    ];
  }

  static List<EventModel> getEventsForCategory(EventCategory category) {
    return getEvents().where((event) => event.category == category).toList();
  }

  static List<EventModel> getUpcomingEvents() {
    final now = DateTime.now();
    return getEvents().where((event) => event.date.isAfter(now)).toList();
  }
}