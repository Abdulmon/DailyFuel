class HabitModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final int pointsPerCompletion;
  final List<DateTime> completedDates;
  final String userId;
  final DateTime createdAt;
  final String iconName;
  final bool isCustom;
  final int streakCount;
  final Map<String, int> progress; // For storing weekly/monthly progress
  final List<String> tags; // For personalization algorithm
  final double difficulty; // 1.0 = easy, 5.0 = very hard
  final int estimatedTimeMinutes; // Time to complete
  final bool isPositive; // true = good habit, false = bad habit to avoid
  final Map<String, Map<String, dynamic>> environmentalMetrics; // date string (yyyy-MM-dd) -> metrics
  final List<String> tips;

  HabitModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.pointsPerCompletion = 10,
    this.completedDates = const [],
    required this.userId,
    required this.createdAt,
    required this.iconName,
    this.isCustom = false,
    this.streakCount = 0,
    this.progress = const {},
    this.tags = const [],
    this.difficulty = 2.0,
    this.estimatedTimeMinutes = 15,
    this.isPositive = true,
    this.environmentalMetrics = const {},
    this.tips = const [],
  });

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      pointsPerCompletion: map['pointsPerCompletion'] ?? 10,
      completedDates: (map['completedDates'] as List<dynamic>?)
      ?.map((date) => date.toDate() as DateTime)
      .toList() ?? [],
      userId: map['userId'] ?? '',
      createdAt: map['createdAt']?.toDate() ?? DateTime.now(),
      iconName: map['iconName'] ?? 'default_habit',
      isCustom: map['isCustom'] ?? false,
      streakCount: map['streakCount'] ?? 0,
      progress: Map<String, int>.from(map['progress'] ?? {}),
      tags: List<String>.from(map['tags'] ?? []),
      difficulty: (map['difficulty'] ?? 2.0).toDouble(),
      estimatedTimeMinutes: map['estimatedTimeMinutes'] ?? 15,
      isPositive: map['isPositive'] ?? true,
      environmentalMetrics: map['environmentalMetrics'] != null
        ? Map<String, Map<String, dynamic>>.from((map['environmentalMetrics'] as Map).map((k, v) => MapEntry(k, Map<String, dynamic>.from(v))))
        : {},
      tips: map['tips'] != null ? List<String>.from(map['tips']) : [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'pointsPerCompletion': pointsPerCompletion,
      'completedDates': completedDates,
      'userId': userId,
      'createdAt': createdAt,
      'iconName': iconName,
      'isCustom': isCustom,
      'streakCount': streakCount,
      'progress': progress,
      'tags': tags,
      'difficulty': difficulty,
      'estimatedTimeMinutes': estimatedTimeMinutes,
      'isPositive': isPositive,
      'environmentalMetrics': environmentalMetrics,
      'tips': tips,
    };
  }

  bool isCompletedToday() {
    final today = DateTime.now();
    final formattedToday = DateTime(today.year, today.month, today.day);
    
    return completedDates.any((date) {
      final formattedDate = DateTime(date.year, date.month, date.day);
      return formattedDate.isAtSameMomentAs(formattedToday);
    });
  }

  int getCompletionsInCurrentMonth() {
    final now = DateTime.now();
    return completedDates.where((date) => 
      date.month == now.month && 
      date.year == now.year
    ).length;
  }

  String getMonthlyProgressKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}';
  }

  double getConsistencyRate() {
    if (completedDates.isEmpty) return 0.0;
    
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    
    int daysSinceStart = now.difference(startOfMonth).inDays + 1;
    daysSinceStart = daysSinceStart > daysInMonth ? daysInMonth : daysSinceStart;
    
    if (daysSinceStart == 0) return 0.0;
    
    final completionsThisMonth = getCompletionsInCurrentMonth();
    return completionsThisMonth / daysSinceStart;
  }

  HabitModel copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    int? pointsPerCompletion,
    List<DateTime>? completedDates,
    String? userId,
    DateTime? createdAt,
    String? iconName,
    bool? isCustom,
    int? streakCount,
    Map<String, int>? progress,
    List<String>? tags,
    double? difficulty,
    int? estimatedTimeMinutes,
    bool? isPositive,
    Map<String, Map<String, dynamic>>? environmentalMetrics,
    List<String>? tips,
  }) {
    return HabitModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      pointsPerCompletion: pointsPerCompletion ?? this.pointsPerCompletion,
      completedDates: completedDates ?? this.completedDates,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      iconName: iconName ?? this.iconName,
      isCustom: isCustom ?? this.isCustom,
      streakCount: streakCount ?? this.streakCount,
      progress: progress ?? this.progress,
      tags: tags ?? this.tags,
      difficulty: difficulty ?? this.difficulty,
      estimatedTimeMinutes: estimatedTimeMinutes ?? this.estimatedTimeMinutes,
      isPositive: isPositive ?? this.isPositive,
      environmentalMetrics: environmentalMetrics ?? this.environmentalMetrics,
      tips: tips ?? this.tips,
    );
  }
}

class PredefinedHabits {
  static List<HabitModel> getAllHabits(String userId) {
    final now = DateTime.now();
    return [
      // Environmental Habits (Good)
      HabitModel(
        id: 'recycle_daily',
        name: 'Recycle Daily',
        description: 'Sort and recycle your waste every day',
        category: 'Environmental',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'recycling',
        tags: ['environment', 'waste', 'sustainability', 'daily'],
        difficulty: 1.5,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Rinse containers before recycling to avoid contamination.',
          'Check your local recycling rules for accepted materials.',
          'Keep a recycling bin in every room to make it easy.'
        ],
      ),
      HabitModel(
        id: 'save_water',
        name: 'Save Water',
        description: 'Reduce water usage by taking shorter showers',
        category: 'Environmental',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'water_drop',
        tags: ['environment', 'water', 'conservation', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 10,
        isPositive: true,
        tips: [
          'Turning off the tap while brushing your teeth can save up to 8 gallons of water a day.',
          'Collect rainwater for watering plants.',
          'Fix leaky faucets to prevent water waste.'
        ],
      ),
      HabitModel(
        id: 'energy_conservation',
        name: 'Energy Conservation',
        description: 'Turn off lights and unplug electronics when not in use',
        category: 'Environmental',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'lightbulb',
        tags: ['environment', 'energy', 'electricity', 'daily'],
        difficulty: 1.0,
        estimatedTimeMinutes: 2,
        isPositive: true,
        tips: [
          'Use LED bulbs—they use at least 75% less energy than incandescent lighting.',
          'Unplug chargers when not in use—they still draw power.',
          'Open curtains during the day to use natural light.'
        ],
      ),
      HabitModel(
        id: 'public_transport',
        name: 'Use Public Transport',
        description: 'Use public transport or carpool instead of driving alone',
        category: 'Environmental',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'directions_bus',
        tags: ['environment', 'transport', 'carbon', 'commute'],
        difficulty: 3.0,
        estimatedTimeMinutes: 30,
        isPositive: true,
        tips: [
          'Using public transport can reduce your carbon footprint by up to 30%.',
          'Carpooling with friends or colleagues saves money and energy.',
          'Plan your route ahead to make your commute smoother.'
        ],
      ),
      HabitModel(
        id: 'plant_based_meal',
        name: 'Plant-based Meal',
        description: 'Have at least one plant-based meal daily',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'local_dining',
        tags: ['health', 'diet', 'environment', 'nutrition'],
        difficulty: 2.5,
        estimatedTimeMinutes: 20,
        isPositive: true,
        tips: [
          'Plant-based meals are rich in fiber and nutrients.',
          'Try Meatless Mondays to start your plant-based journey.',
          'Eating more plants can help lower cholesterol.'
        ],
      ),
      HabitModel(
        id: 'use_reusable_bag',
        name: 'Use Reusable Bag',
        description: 'Bring your own reusable shopping bag',
        category: 'Environmental',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'shopping_bag',
        tags: ['environment', 'plastic', 'shopping', 'reusable'],
        difficulty: 1.0,
        estimatedTimeMinutes: 1,
        isPositive: true,
        tips: [
          'Keep a reusable bag in your car or backpack so you never forget it.',
          'One reusable bag can replace hundreds of single-use plastic bags.',
          'Wash your reusable bags regularly to keep them clean.'
        ],
      ),
      HabitModel(
        id: 'compost_waste',
        name: 'Compost Organic Waste',
        description: 'Compost food scraps and organic waste',
        category: 'Environmental',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'eco',
        tags: ['environment', 'compost', 'waste', 'organic'],
        difficulty: 2.0,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Composting reduces landfill waste and creates nutrient-rich soil.',
          'You can compost fruit peels, coffee grounds, and eggshells.',
          'Turn your compost pile regularly to speed up decomposition.'
        ],
      ),
      HabitModel(
        id: 'buy_local',
        name: 'Buy Local Products',
        description: 'Purchase locally produced goods to reduce carbon footprint',
        category: 'Environmental',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'store',
        tags: ['environment', 'local', 'shopping', 'carbon'],
        difficulty: 2.5,
        estimatedTimeMinutes: 15,
        isPositive: true,
        tips: [
          'Buying local supports your community and reduces transportation emissions.',
          'Visit farmers markets for fresh, local produce.',
          'Local products are often fresher and have a smaller carbon footprint.'
        ],
      ),
      HabitModel(
        id: 'reduce_meat',
        name: 'Reduce Meat Consumption',
        description: 'Have meat-free days to reduce environmental impact',
        category: 'Health',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'restaurant',
        tags: ['health', 'diet', 'environment', 'meat'],
        difficulty: 3.0,
        estimatedTimeMinutes: 25,
        isPositive: true,
        tips: [
          'Try substituting beans or lentils for meat in your favorite recipes.',
          'Reducing meat intake can lower your risk of heart disease.',
          'Meatless meals are often cheaper and better for the planet.'
        ],
      ),
      HabitModel(
        id: 'use_bike',
        name: 'Use Bicycle',
        description: 'Use bicycle for short trips instead of motor vehicles',
        category: 'Environmental',
        pointsPerCompletion: 30,
        userId: userId,
        createdAt: now,
        iconName: 'directions_bike',
        tags: ['environment', 'transport', 'exercise', 'carbon'],
        difficulty: 3.5,
        estimatedTimeMinutes: 45,
        isPositive: true,
        tips: [
          'Cycling is a great way to stay fit and reduce emissions.',
          'Always wear a helmet and follow traffic rules.',
          'Short bike trips can save you money on gas.'
        ],
      ),
      HabitModel(
        id: 'plant_tree',
        name: 'Plant a Tree',
        description: 'Plant a tree or support tree planting initiatives',
        category: 'Environmental',
        pointsPerCompletion: 50,
        userId: userId,
        createdAt: now,
        iconName: 'park',
        tags: ['environment', 'trees', 'carbon', 'biodiversity'],
        difficulty: 4.0,
        estimatedTimeMinutes: 120,
        isPositive: true,
        tips: [
          'Trees absorb CO₂ and provide oxygen for us to breathe.',
          'Planting native species helps local wildlife.',
          'Support reforestation projects in your area.'
        ],
      ),
      HabitModel(
        id: 'use_solar_energy',
        name: 'Use Solar Energy',
        description: 'Use solar-powered devices or support renewable energy',
        category: 'Environmental',
        pointsPerCompletion: 40,
        userId: userId,
        createdAt: now,
        iconName: 'wb_sunny',
        tags: ['environment', 'energy', 'renewable', 'solar'],
        difficulty: 4.5,
        estimatedTimeMinutes: 60,
        isPositive: true,
        tips: [
          'Solar panels can reduce your electricity bill.',
          'Solar-powered chargers are great for travel and emergencies.',
          'Switching to renewable energy helps fight climate change.'
        ],
      ),
      HabitModel(
        id: 'reduce_plastic',
        name: 'Reduce Plastic Use',
        description: 'Avoid single-use plastics and use alternatives',
        category: 'Environmental',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'no_drinks',
        tags: ['environment', 'plastic', 'waste', 'pollution'],
        difficulty: 2.5,
        estimatedTimeMinutes: 10,
        isPositive: true,
        tips: [
          'Carry a reusable water bottle to avoid buying plastic bottles.',
          'Say no to plastic straws and cutlery when eating out.',
          'Choose products with minimal or recyclable packaging.'
        ],
      ),
      HabitModel(
        id: 'use_eco_products',
        name: 'Use Eco-friendly Products',
        description: 'Choose environmentally friendly cleaning and personal care products',
        category: 'Environmental',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'cleaning_services',
        tags: ['environment', 'eco-friendly', 'chemicals', 'health'],
        difficulty: 2.0,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Look for eco-labels when shopping for cleaning products.',
          'Natural ingredients are often safer for your health and the environment.',
          'DIY cleaners with vinegar and baking soda are effective and cheap.'
        ],
      ),
      HabitModel(
        id: 'support_eco_brands',
        name: 'Support Eco Brands',
        description: 'Purchase from companies with strong environmental policies',
        category: 'Environmental',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'verified',
        tags: ['environment', 'shopping', 'sustainability', 'brands'],
        difficulty: 3.0,
        estimatedTimeMinutes: 15,
        isPositive: true,
        tips: [
          'Research brands for their sustainability practices.',
          'Support companies that use recycled materials.',
          'Eco brands often give back to environmental causes.'
        ],
      ),

      // Health Habits (Good)
      HabitModel(
        id: 'exercise_daily',
        name: 'Exercise Daily',
        description: 'Engage in physical activity for at least 30 minutes',
        category: 'Health',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'fitness_center',
        tags: ['health', 'exercise', 'fitness', 'daily'],
        difficulty: 3.0,
        estimatedTimeMinutes: 30,
        isPositive: true,
        tips: [
          'Find a workout buddy to stay motivated.',
          'Even a brisk walk counts as exercise.',
          'Consistency is more important than intensity.'
        ],
      ),
      HabitModel(
        id: 'drink_water',
        name: 'Drink 8 Glasses of Water',
        description: 'Stay hydrated by drinking 8 glasses of water daily',
        category: 'Health',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'local_drink',
        tags: ['health', 'hydration', 'daily', 'wellness'],
        difficulty: 2.0,
        estimatedTimeMinutes: 1,
        isPositive: true,
        tips: [
          'Carry a water bottle with you throughout the day.',
          'Drinking water before meals can help control appetite.',
          'Add a slice of lemon or cucumber for flavor.'
        ],
      ),
      HabitModel(
        id: 'get_sleep',
        name: 'Get 8 Hours of Sleep',
        description: 'Ensure you get adequate sleep for better health',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'bedtime',
        tags: ['health', 'sleep', 'wellness', 'daily'],
        difficulty: 2.5,
        estimatedTimeMinutes: 480,
        isPositive: true,
        tips: [
          'Stick to a consistent sleep schedule, even on weekends.',
          'Avoid screens at least 30 minutes before bedtime.',
          'A cool, dark room helps you sleep better.'
        ],
      ),
      HabitModel(
        id: 'meditation',
        name: 'Practice Meditation',
        description: 'Spend 10-15 minutes in meditation or mindfulness',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'self_improvement',
        tags: ['health', 'mental', 'meditation', 'wellness'],
        difficulty: 2.5,
        estimatedTimeMinutes: 15,
        isPositive: true,
        tips: [
          'Start with just 2 minutes a day and build up.',
          'Focus on your breath to anchor your mind.',
          'Guided meditation apps can help beginners.'
        ],
      ),
      HabitModel(
        id: 'read_books',
        name: 'Read for 30 Minutes',
        description: 'Read books or educational content daily',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'book',
        tags: ['learning', 'education', 'personal', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 30,
        isPositive: true,
        tips: [
          'Carry a book or e-reader with you for spare moments.',
          'Audiobooks are a great way to read on the go.',
          'Join a book club to stay motivated.'
        ],
      ),
      HabitModel(
        id: 'limit_screen_time',
        name: 'Limit Screen Time',
        description: 'Reduce non-essential screen time by 1 hour',
        category: 'Health',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'phone_android',
        tags: ['health', 'digital', 'wellness', 'daily'],
        difficulty: 3.0,
        estimatedTimeMinutes: 60,
        isPositive: true,
        tips: [
          'Set app limits on your phone to avoid overuse.',
          'Replace screen time with a hobby or outdoor activity.',
          'Take regular breaks from screens to rest your eyes.'
        ],
      ),
      HabitModel(
        id: 'eat_breakfast',
        name: 'Eat Healthy Breakfast',
        description: 'Start your day with a nutritious breakfast',
        category: 'Health',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'breakfast_dining',
        tags: ['health', 'nutrition', 'breakfast', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 15,
        isPositive: true,
        tips: [
          'Include protein and fiber for lasting energy.',
          'Overnight oats are a quick, healthy option.',
          'Avoid sugary cereals for a better start.'
        ],
      ),
      HabitModel(
        id: 'take_vitamins',
        name: 'Take Daily Vitamins',
        description: 'Take your daily vitamins and supplements',
        category: 'Health',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'medication',
        tags: ['health', 'vitamins', 'supplements', 'daily'],
        difficulty: 1.0,
        estimatedTimeMinutes: 1,
        isPositive: true,
        tips: [
          'Set a daily reminder to take your vitamins.',
          'Pair vitamins with a meal for better absorption.',
          'Consult your doctor for personalized supplement advice.'
        ],
      ),
      HabitModel(
        id: 'stretch_daily',
        name: 'Daily Stretching',
        description: 'Perform stretching exercises for flexibility',
        category: 'Health',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'accessibility',
        tags: ['health', 'flexibility', 'exercise', 'daily'],
        difficulty: 1.5,
        estimatedTimeMinutes: 10,
        isPositive: true,
        tips: [
          'Stretch after waking up to start your day right.',
          'Hold each stretch for at least 20 seconds.',
          'Stretching improves circulation and reduces injury risk.'
        ],
      ),
      HabitModel(
        id: 'walk_10000_steps',
        name: 'Walk 10,000 Steps',
        description: 'Achieve 10,000 steps daily for better health',
        category: 'Health',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'directions_walk',
        tags: ['health', 'exercise', 'walking', 'daily'],
        difficulty: 3.0,
        estimatedTimeMinutes: 90,
        isPositive: true,
        tips: [
          'Take the stairs instead of the elevator.',
          'Break up your steps throughout the day.',
          'Walking meetings are a healthy alternative to sitting.'
        ],
      ),
      HabitModel(
        id: 'yoga_practice',
        name: 'Practice Yoga',
        description: 'Do yoga poses for flexibility and mental wellness',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'self_improvement',
        tags: ['health', 'yoga', 'flexibility', 'mental'],
        difficulty: 2.5,
        estimatedTimeMinutes: 20,
        isPositive: true,
        tips: [
          'Yoga can help reduce stress and improve flexibility.',
          'Try a beginner video if you are new to yoga.',
          'Practice in the morning for a calm start to your day.'
        ],
      ),
      HabitModel(
        id: 'eat_fruits',
        name: 'Eat 5 Fruits Daily',
        description: 'Consume at least 5 servings of fruits and vegetables',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'local_florist',
        tags: ['health', 'nutrition', 'fruits', 'vegetables'],
        difficulty: 2.5,
        estimatedTimeMinutes: 10,
        isPositive: true,
        tips: [
          'Keep cut fruit in the fridge for a quick snack.',
          'Blend fruits into smoothies for variety.',
          'Eat a rainbow of fruits and veggies for more nutrients.'
        ],
      ),
      HabitModel(
        id: 'practice_good_posture',
        name: 'Practice Good Posture',
        description: 'Maintain proper posture throughout the day',
        category: 'Health',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'accessibility_new',
        tags: ['health', 'posture', 'ergonomics', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 0,
        isPositive: true,
        tips: [
          'Sit with your feet flat on the floor and shoulders relaxed.',
          'Take posture breaks if you work at a desk.',
          'Good posture can help prevent back pain.'
        ],
      ),
      HabitModel(
        id: 'take_breaks',
        name: 'Take Regular Breaks',
        description: 'Take short breaks every hour during work',
        category: 'Health',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'timer',
        tags: ['health', 'breaks', 'productivity', 'wellness'],
        difficulty: 1.5,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Stand up and stretch every hour to boost circulation.',
          'Short breaks can improve focus and productivity.',
          'Use a timer to remind yourself to take breaks.'
        ],
      ),
      HabitModel(
        id: 'practice_deep_breathing',
        name: 'Deep Breathing Exercise',
        description: 'Practice deep breathing for stress relief',
        category: 'Health',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'air',
        tags: ['health', 'breathing', 'stress', 'relaxation'],
        difficulty: 1.0,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Inhale deeply through your nose and exhale slowly through your mouth.',
          'Deep breathing can help lower blood pressure.',
          'Practice deep breathing before bed to relax.'
        ],
      ),
      HabitModel(
        id: 'drink_green_tea',
        name: 'Drink Green Tea',
        description: 'Replace coffee with green tea for antioxidants',
        category: 'Health',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'local_cafe',
        tags: ['health', 'tea', 'antioxidants', 'beverages'],
        difficulty: 1.5,
        estimatedTimeMinutes: 5,
        isPositive: true,
        tips: [
          'Green tea contains antioxidants that support health.',
          'Try it hot or iced for variety.',
          'Limit sugar to keep your tea healthy.'
        ],
      ),

      // Personal Development (Good)
      HabitModel(
        id: 'learn_new_skill',
        name: 'Learn New Skill',
        description: 'Spend time learning a new skill or hobby',
        category: 'Personal Development',
        pointsPerCompletion: 30,
        userId: userId,
        createdAt: now,
        iconName: 'school',
        tags: ['learning', 'skills', 'personal', 'growth'],
        difficulty: 3.5,
        estimatedTimeMinutes: 60,
        isPositive: true,
      ),
      HabitModel(
        id: 'practice_gratitude',
        name: 'Practice Gratitude',
        description: 'Write down 3 things you are grateful for',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'favorite',
        tags: ['mental', 'gratitude', 'wellness', 'daily'],
        difficulty: 1.5,
        estimatedTimeMinutes: 5,
        isPositive: true,
      ),
      HabitModel(
        id: 'call_family',
        name: 'Call Family/Friends',
        description: 'Maintain relationships by calling loved ones',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'phone',
        tags: ['social', 'relationships', 'communication'],
        difficulty: 2.0,
        estimatedTimeMinutes: 15,
        isPositive: true,
      ),
      HabitModel(
        id: 'journal_daily',
        name: 'Daily Journaling',
        description: 'Write in your journal for self-reflection',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'edit_note',
        tags: ['mental', 'reflection', 'writing', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 10,
        isPositive: true,
      ),
      HabitModel(
        id: 'plan_tomorrow',
        name: 'Plan Tomorrow',
        description: 'Plan your tasks and goals for tomorrow',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'schedule',
        tags: ['productivity', 'planning', 'organization', 'daily'],
        difficulty: 2.0,
        estimatedTimeMinutes: 10,
        isPositive: true,
      ),
      HabitModel(
        id: 'read_news',
        name: 'Read Daily News',
        description: 'Stay informed by reading current events',
        category: 'Personal Development',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'newspaper',
        tags: ['learning', 'news', 'awareness', 'daily'],
        difficulty: 1.5,
        estimatedTimeMinutes: 15,
        isPositive: true,
      ),
      HabitModel(
        id: 'practice_mindfulness',
        name: 'Practice Mindfulness',
        description: 'Be present and mindful in daily activities',
        category: 'Personal Development',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'psychology',
        tags: ['mental', 'mindfulness', 'awareness', 'daily'],
        difficulty: 2.5,
        estimatedTimeMinutes: 10,
        isPositive: true,
      ),
      HabitModel(
        id: 'set_goals',
        name: 'Set Weekly Goals',
        description: 'Set and review personal goals weekly',
        category: 'Personal Development',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'flag',
        tags: ['planning', 'goals', 'motivation', 'weekly'],
        difficulty: 2.0,
        estimatedTimeMinutes: 20,
        isPositive: true,
      ),
      HabitModel(
        id: 'learn_language',
        name: 'Learn New Language',
        description: 'Practice a new language for 15 minutes',
        category: 'Personal Development',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'language',
        tags: ['learning', 'language', 'skills', 'daily'],
        difficulty: 3.0,
        estimatedTimeMinutes: 15,
        isPositive: true,
      ),
      HabitModel(
        id: 'volunteer_time',
        name: 'Volunteer Time',
        description: 'Spend time helping others in the community',
        category: 'Social',
        pointsPerCompletion: 40,
        userId: userId,
        createdAt: now,
        iconName: 'volunteer_activism',
        tags: ['social', 'volunteering', 'community', 'helping'],
        difficulty: 4.0,
        estimatedTimeMinutes: 120,
        isPositive: true,
      ),
      HabitModel(
        id: 'donate_items',
        name: 'Donate Unused Items',
        description: 'Donate clothes or items you no longer need',
        category: 'Social',
        pointsPerCompletion: 30,
        userId: userId,
        createdAt: now,
        iconName: 'card_giftcard',
        tags: ['social', 'donation', 'charity', 'decluttering'],
        difficulty: 2.5,
        estimatedTimeMinutes: 30,
        isPositive: true,
      ),
      HabitModel(
        id: 'support_local_business',
        name: 'Support Local Business',
        description: 'Purchase from local small businesses',
        category: 'Social',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'storefront',
        tags: ['social', 'local', 'business', 'community'],
        difficulty: 2.0,
        estimatedTimeMinutes: 15,
        isPositive: true,
      ),
      HabitModel(
        id: 'share_knowledge',
        name: 'Share Knowledge',
        description: 'Teach or share knowledge with others',
        category: 'Social',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'share',
        tags: ['social', 'teaching', 'knowledge', 'helping'],
        difficulty: 3.0,
        estimatedTimeMinutes: 30,
        isPositive: true,
      ),
      HabitModel(
        id: 'attend_community_event',
        name: 'Attend Community Event',
        description: 'Participate in local community events',
        category: 'Social',
        pointsPerCompletion: 30,
        userId: userId,
        createdAt: now,
        iconName: 'event',
        tags: ['social', 'community', 'events', 'participation'],
        difficulty: 3.5,
        estimatedTimeMinutes: 180,
        isPositive: true,
      ),
      HabitModel(
        id: 'practice_active_listening',
        name: 'Practice Active Listening',
        description: 'Listen attentively without interrupting others',
        category: 'Social',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'hearing',
        tags: ['social', 'communication', 'listening', 'respect'],
        difficulty: 2.5,
        estimatedTimeMinutes: 0,
        isPositive: true,
      ),
      HabitModel(
        id: 'give_compliments',
        name: 'Give Genuine Compliments',
        description: 'Give sincere compliments to others daily',
        category: 'Social',
        pointsPerCompletion: 10,
        userId: userId,
        createdAt: now,
        iconName: 'thumb_up',
        tags: ['social', 'kindness', 'positivity', 'daily'],
        difficulty: 1.5,
        estimatedTimeMinutes: 1,
        isPositive: true,
      ),
      HabitModel(
        id: 'practice_empathy',
        name: 'Practice Empathy',
        description: 'Try to understand others\' perspectives',
        category: 'Social',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'psychology',
        tags: ['social', 'empathy', 'understanding', 'compassion'],
        difficulty: 2.5,
        estimatedTimeMinutes: 5,
        isPositive: true,
      ),

      // Bad Habits to Avoid (Negative)
      HabitModel(
        id: 'avoid_smoking',
        name: 'Avoid Smoking',
        description: 'Resist the urge to smoke cigarettes',
        category: 'Health',
        pointsPerCompletion: 50,
        userId: userId,
        createdAt: now,
        iconName: 'smoke_free',
        tags: ['health', 'smoking', 'addiction', 'avoid'],
        difficulty: 4.0,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Identify triggers and replace them with healthier habits.',
          'Join a support group for quitting.',
          'Consider nicotine replacement therapy.'
        ],
      ),
      HabitModel(
        id: 'avoid_junk_food',
        name: 'Avoid Junk Food',
        description: 'Resist eating unhealthy processed foods',
        category: 'Health',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'no_food',
        tags: ['health', 'diet', 'nutrition', 'avoid'],
        difficulty: 3.0,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Plan your meals ahead to avoid impulse buys.',
          'Replace processed snacks with fresh fruits.',
          'Read food labels to avoid hidden sugars.'
        ],
      ),
      HabitModel(
        id: 'avoid_late_nights',
        name: 'Avoid Late Nights',
        description: 'Go to bed before midnight for better sleep',
        category: 'Health',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'bedtime',
        tags: ['health', 'sleep', 'schedule', 'avoid'],
        difficulty: 3.5,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Set a bedtime and stick to it.',
          'Create a relaxing bedtime routine.',
          'Avoid screens and bright lights before bed.'
        ],
      ),
      HabitModel(
        id: 'avoid_procrastination',
        name: 'Avoid Procrastination',
        description: 'Complete tasks on time without delay',
        category: 'Personal Development',
        pointsPerCompletion: 30,
        userId: userId,
        createdAt: now,
        iconName: 'timer',
        tags: ['productivity', 'time', 'focus', 'avoid'],
        difficulty: 4.0,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Break down large tasks into smaller, manageable steps.',
          'Use a to-do list to visualize your progress.',
          'Reward yourself for completing tasks on time.'
        ],
      ),
      HabitModel(
        id: 'avoid_overspending',
        name: 'Avoid Overspending',
        description: 'Stick to your budget and avoid unnecessary purchases',
        category: 'Personal Development',
        pointsPerCompletion: 25,
        userId: userId,
        createdAt: now,
        iconName: 'account_balance_wallet',
        tags: ['finance', 'budget', 'spending', 'avoid'],
        difficulty: 3.5,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Track your spending and set a limit.',
          'Use cash for purchases to be more mindful.',
          'Compare prices before making a purchase.'
        ],
      ),
      HabitModel(
        id: 'avoid_negative_thoughts',
        name: 'Avoid Negative Thoughts',
        description: 'Replace negative thoughts with positive ones',
        category: 'Personal Development',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'sentiment_satisfied',
        tags: ['mental', 'positivity', 'mindset', 'avoid'],
        difficulty: 3.0,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Write down your negative thoughts and replace them with positive affirmations.',
          'Practice gratitude and mindfulness to shift your mindset.',
          'Talk to a trusted friend or therapist.'
        ],
      ),
      HabitModel(
        id: 'avoid_gossip',
        name: 'Avoid Gossip',
        description: 'Refrain from spreading rumors or gossip',
        category: 'Social',
        pointsPerCompletion: 15,
        userId: userId,
        createdAt: now,
        iconName: 'do_not_disturb',
        tags: ['social', 'gossip', 'respect', 'avoid'],
        difficulty: 2.5,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Practice active listening and empathy.',
          'Mind your own words and actions.',
          'If you hear gossip, don\'t participate.'
        ],
      ),
      HabitModel(
        id: 'avoid_waste',
        name: 'Avoid Food Waste',
        description: 'Plan meals to avoid throwing away food',
        category: 'Environmental',
        pointsPerCompletion: 20,
        userId: userId,
        createdAt: now,
        iconName: 'no_food',
        tags: ['environment', 'waste', 'food', 'avoid'],
        difficulty: 2.5,
        estimatedTimeMinutes: 0,
        isPositive: false,
        tips: [
          'Plan your meals for the week and stick to them.',
          'Use leftovers creatively.',
          'Don\'t buy more than you can eat.'
        ],
      ),
    ];
  }

  static List<HabitModel> getHabits(String userId) {
    // Return a subset for initial setup - users can add more later
    return getAllHabits(userId).take(10).toList();
  }

  static List<String> getAllCategories() {
    return ['Environmental', 'Health', 'Personal Development', 'Social'];
  }

  static List<String> getAllTags() {
    return [
      'environment', 'health', 'diet', 'exercise', 'mental', 'productivity',
      'learning', 'social', 'daily', 'weekly', 'easy', 'medium', 'hard',
      'sustainability', 'wellness', 'personal', 'growth', 'avoid'
    ];
  }
}