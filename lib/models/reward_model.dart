

class BadgeModel {
  final String id;
  final String name;
  final String description;
  final String iconName;
  final String category;
  final int requiredPoints;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final String imageUrl;
  final String difficulty;

  BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.category,
    required this.requiredPoints,
    this.isUnlocked = false,
    this.unlockedAt,
    this.imageUrl = '',
    this.difficulty = 'easy',
  });

  factory BadgeModel.fromMap(Map<String, dynamic> map) {
    return BadgeModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      iconName: map['iconName'] ?? '',
      category: map['category'] ?? '',
      requiredPoints: map['requiredPoints'] ?? 0,
      isUnlocked: map['isUnlocked'] ?? false,
      unlockedAt: map['unlockedAt']?.toDate(),
      imageUrl: map['imageUrl'] ?? '',
      difficulty: map['difficulty'] ?? 'easy',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'iconName': iconName,
      'category': category,
      'requiredPoints': requiredPoints,
      'isUnlocked': isUnlocked,
      'unlockedAt': unlockedAt,
      'imageUrl': imageUrl,
      'difficulty': difficulty,
    };
  }

  BadgeModel copyWith({
    String? id,
    String? name,
    String? description,
    String? iconName,
    String? category,
    int? requiredPoints,
    bool? isUnlocked,
    DateTime? unlockedAt,
    String? imageUrl,
    String? difficulty,
  }) {
    return BadgeModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
      category: category ?? this.category,
      requiredPoints: requiredPoints ?? this.requiredPoints,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      imageUrl: imageUrl ?? this.imageUrl,
      difficulty: difficulty ?? this.difficulty,
    );
  }
}

class MerchandiseModel {
  final String id;
  final String name;
  final String description;
  final double originalPrice;
  final double discountedPrice;
  final int pointsRequired;
  final String category;
  final String imageUrl;
  final bool isAvailable;
  final int stockQuantity;
  final String brand;
  final List<String> tags;
  final bool isRedeemed;
  final String? discountCode;

  MerchandiseModel({
    required this.id,
    required this.name,
    required this.description,
    required this.originalPrice,
    required this.discountedPrice,
    required this.pointsRequired,
    required this.category,
    this.imageUrl = '',
    this.isAvailable = true,
    this.stockQuantity = 0,
    this.brand = '',
    this.tags = const [],
    this.isRedeemed = false,
    this.discountCode,
  });

  factory MerchandiseModel.fromMap(Map<String, dynamic> map) {
    return MerchandiseModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      originalPrice: (map['originalPrice'] ?? 0.0).toDouble(),
      discountedPrice: (map['discountedPrice'] ?? 0.0).toDouble(),
      pointsRequired: map['pointsRequired'] ?? 0,
      category: map['category'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      isAvailable: map['isAvailable'] ?? true,
      stockQuantity: map['stockQuantity'] ?? 0,
      brand: map['brand'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      isRedeemed: map['isRedeemed'] ?? false,
      discountCode: map['discountCode'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'originalPrice': originalPrice,
      'discountedPrice': discountedPrice,
      'pointsRequired': pointsRequired,
      'category': category,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
      'stockQuantity': stockQuantity,
      'brand': brand,
      'tags': tags,
      'isRedeemed': isRedeemed,
      'discountCode': discountCode,
    };
  }

  double get discountPercentage {
    if (originalPrice == 0) return 0.0;
    return ((originalPrice - discountedPrice) / originalPrice * 100).roundToDouble();
  }

  MerchandiseModel copyWith({
    String? id,
    String? name,
    String? description,
    double? originalPrice,
    double? discountedPrice,
    int? pointsRequired,
    String? category,
    String? imageUrl,
    bool? isAvailable,
    int? stockQuantity,
    String? brand,
    List<String>? tags,
    bool? isRedeemed,
    String? discountCode,
  }) {
    return MerchandiseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      originalPrice: originalPrice ?? this.originalPrice,
      discountedPrice: discountedPrice ?? this.discountedPrice,
      pointsRequired: pointsRequired ?? this.pointsRequired,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      brand: brand ?? this.brand,
      tags: tags ?? this.tags,
      isRedeemed: isRedeemed ?? this.isRedeemed,
      discountCode: discountCode ?? this.discountCode,
    );
  }
}

class RewardTransactionModel {
  final String id;
  final String userId;
  final String type; // 'badge_earned', 'merchandise_purchased', 'points_earned'
  final int points;
  final String description;
  final DateTime timestamp;
  final String? itemId; // badge id or merchandise id
  final Map<String, dynamic> metadata;

  RewardTransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.points,
    required this.description,
    required this.timestamp,
    this.itemId,
    this.metadata = const {},
  });

  factory RewardTransactionModel.fromMap(Map<String, dynamic> map) {
    return RewardTransactionModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: map['type'] ?? '',
      points: map['points'] ?? 0,
      description: map['description'] ?? '',
      timestamp: map['timestamp']?.toDate() ?? DateTime.now(),
      itemId: map['itemId'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'points': points,
      'description': description,
      'timestamp': timestamp,
      'itemId': itemId,
      'metadata': metadata,
    };
  }

  RewardTransactionModel copyWith({
    String? id,
    String? userId,
    String? type,
    int? points,
    String? description,
    DateTime? timestamp,
    String? itemId,
    Map<String, dynamic>? metadata,
  }) {
    return RewardTransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      points: points ?? this.points,
      description: description ?? this.description,
      timestamp: timestamp ?? this.timestamp,
      itemId: itemId ?? this.itemId,
      metadata: metadata ?? this.metadata,
    );
  }
}

class PredefinedBadges {
  static List<BadgeModel> getAllBadges() {
    return [
      // Beginner Badges
      BadgeModel(
        id: 'first_habit',
        name: 'First Steps',
        description: 'Complete your first point-earned habit',
        iconName: 'emoji_events',
        category: 'Beginner',
        requiredPoints: 10,
      ),
      BadgeModel(
        id: 'week_streak',
        name: 'Week Warrior',
        description: 'Maintain a 7-day streak',
        iconName: 'local_fire_department',
        category: 'Streak',
        requiredPoints: 50,
      ),
      BadgeModel(
        id: 'month_streak',
        name: 'Monthly Master',
        description: 'Maintain a 30-day streak',
        iconName: 'calendar_today',
        category: 'Streak',
        requiredPoints: 200,
      ),
      BadgeModel(
        id: 'eco_starter',
        name: 'Eco Starter',
        description: 'Complete 10 environmental habits',
        iconName: 'eco',
        category: 'Environmental',
        requiredPoints: 100,
      ),
      BadgeModel(
        id: 'health_beginner',
        name: 'Health Beginner',
        description: 'Complete 10 health habits',
        iconName: 'favorite',
        category: 'Health',
        requiredPoints: 100,
      ),
      
      // Intermediate Badges
      BadgeModel(
        id: 'eco_warrior',
        name: 'Eco Warrior',
        description: 'Complete 50 environmental habits',
        iconName: 'nature',
        category: 'Environmental',
        requiredPoints: 500,
      ),
      BadgeModel(
        id: 'health_enthusiast',
        name: 'Health Enthusiast',
        description: 'Complete 50 health habits',
        iconName: 'fitness_center',
        category: 'Health',
        requiredPoints: 500,
      ),
      BadgeModel(
        id: 'challenge_champion',
        name: 'Challenge Champion',
        description: 'Complete 5 community challenges',
        iconName: 'emoji_events',
        category: 'Challenges',
        requiredPoints: 300,
      ),
      BadgeModel(
        id: 'point_collector',
        name: 'Point Collector',
        description: 'Earn 1000 points',
        iconName: 'stars',
        category: 'Points',
        requiredPoints: 1000,
      ),
      
      // Advanced Badges
      BadgeModel(
        id: 'eco_master',
        name: 'Eco Master',
        description: 'Complete 100 environmental habits',
        iconName: 'park',
        category: 'Environmental',
        requiredPoints: 1000,
      ),
      BadgeModel(
        id: 'health_master',
        name: 'Health Master',
        description: 'Complete 100 health habits',
        iconName: 'health_and_safety',
        category: 'Health',
        requiredPoints: 1000,
      ),
      BadgeModel(
        id: 'streak_legend',
        name: 'Streak Legend',
        description: 'Maintain a 100-day streak',
        iconName: 'whatshot',
        category: 'Streak',
        requiredPoints: 2000,
      ),
      BadgeModel(
        id: 'community_leader',
        name: 'Community Leader',
        description: 'Participate in 10 community events',
        iconName: 'groups',
        category: 'Community',
        requiredPoints: 1500,
      ),
    ];
  }
}

class PredefinedMerchandise {
  static List<MerchandiseModel> getAllMerchandise() {
    return [
      // Eco-friendly Products
      MerchandiseModel(
        id: 'reusable_water_bottle',
        name: 'Eco-Friendly Water Bottle',
        description: 'BPA-free stainless steel water bottle',
        originalPrice: 25.99,
        discountedPrice: 19.99,
        pointsRequired: 500,
        category: 'Eco-Friendly',
        brand: 'EcoLife',
        tags: ['water', 'reusable', 'eco-friendly'],
      ),
      MerchandiseModel(
        id: 'bamboo_toothbrush',
        name: 'Bamboo Toothbrush Set',
        description: 'Biodegradable bamboo toothbrushes (pack of 4)',
        originalPrice: 15.99,
        discountedPrice: 12.99,
        pointsRequired: 400,
        category: 'Eco-Friendly',
        brand: 'GreenBrush',
        tags: ['bamboo', 'biodegradable', 'dental'],
      ),
      MerchandiseModel(
        id: 'organic_cotton_tote',
        name: 'Organic Cotton Tote Bag',
        description: 'Reusable shopping bag made from organic cotton',
        originalPrice: 18.99,
        discountedPrice: 14.99,
        pointsRequired: 450,
        category: 'Eco-Friendly',
        brand: 'EcoBag',
        tags: ['cotton', 'reusable', 'shopping'],
      ),
      
      // Health & Wellness
      MerchandiseModel(
        id: 'yoga_mat',
        name: 'Eco-Friendly Yoga Mat',
        description: 'Non-toxic, biodegradable yoga mat',
        originalPrice: 45.99,
        discountedPrice: 35.99,
        pointsRequired: 800,
        category: 'Health & Wellness',
        brand: 'YogaLife',
        tags: ['yoga', 'fitness', 'eco-friendly'],
      ),
      MerchandiseModel(
        id: 'meditation_cushion',
        name: 'Meditation Cushion',
        description: 'Comfortable meditation cushion for mindfulness practice',
        originalPrice: 32.99,
        discountedPrice: 25.99,
        pointsRequired: 600,
        category: 'Health & Wellness',
        brand: 'Mindful',
        tags: ['meditation', 'mindfulness', 'wellness'],
      ),
      MerchandiseModel(
        id: 'vitamin_supplements',
        name: 'Organic Vitamin Pack',
        description: 'Daily vitamin supplements made from organic ingredients',
        originalPrice: 28.99,
        discountedPrice: 22.99,
        pointsRequired: 550,
        category: 'Health & Wellness',
        brand: 'OrganicHealth',
        tags: ['vitamins', 'organic', 'health'],
      ),
      
      // Apparel
      MerchandiseModel(
        id: 'eco_tshirt',
        name: 'Eco-Friendly T-Shirt',
        description: 'Organic cotton t-shirt with sustainability message',
        originalPrice: 24.99,
        discountedPrice: 19.99,
        pointsRequired: 480,
        category: 'Apparel',
        brand: 'EcoWear',
        tags: ['clothing', 'organic', 'cotton'],
      ),
      MerchandiseModel(
        id: 'sustainable_hoodie',
        name: 'Sustainable Hoodie',
        description: 'Warm hoodie made from recycled materials',
        originalPrice: 49.99,
        discountedPrice: 39.99,
        pointsRequired: 900,
        category: 'Apparel',
        brand: 'RecycledWear',
        tags: ['clothing', 'recycled', 'warm'],
      ),
    ];
  }
} 