import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/event_model.dart';

class CategoryUtils {
  // Event Category Colors
  static Color getEventCategoryColor(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return Colors.green;
      case EventCategory.treePlanting:
        return Colors.brown;
      case EventCategory.workshop:
        return Colors.blue;
      case EventCategory.awareness:
        return Colors.purple;
      case EventCategory.fundraiser:
        return Colors.orange;
      case EventCategory.other:
        return Colors.grey;
    }
  }

  // Event Category Icons
  static IconData getEventCategoryIcon(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return Icons.cleaning_services;
      case EventCategory.treePlanting:
        return Icons.park;
      case EventCategory.workshop:
        return Icons.school;
      case EventCategory.awareness:
        return Icons.campaign;
      case EventCategory.fundraiser:
        return Icons.monetization_on;
      case EventCategory.other:
        return Icons.event;
    }
  }

  // Event Category Names
  static String getEventCategoryName(EventCategory category) {
    switch (category) {
      case EventCategory.cleanup:
        return 'Cleanup';
      case EventCategory.treePlanting:
        return 'Tree Planting';
      case EventCategory.workshop:
        return 'Workshop';
      case EventCategory.awareness:
        return 'Awareness';
      case EventCategory.fundraiser:
        return 'Fundraiser';
      case EventCategory.other:
        return 'Other';
    }
  }

  // Habit Category Colors
  static Color getHabitCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.blue;
      case 'personal development':
        return Colors.purple;
      case 'social':
        return Colors.orange;
      case 'custom':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  // Habit Category Icons
  static IconData getHabitCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Icons.eco;
      case 'health':
        return Icons.favorite;
      case 'personal development':
        return Icons.psychology;
      case 'social':
        return Icons.people;
      case 'custom':
        return Icons.add_circle;
      default:
        return Icons.category;
    }
  }

  // Challenge Category Colors
  static Color getChallengeCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.blue;
      case 'personal development':
        return Colors.purple;
      case 'social':
        return Colors.orange;
      case 'fitness':
        return Colors.red;
      case 'nutrition':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  // Challenge Category Icons
  static IconData getChallengeCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Icons.eco;
      case 'health':
        return Icons.favorite;
      case 'personal development':
        return Icons.psychology;
      case 'social':
        return Icons.people;
      case 'fitness':
        return Icons.fitness_center;
      case 'nutrition':
        return Icons.restaurant;
      default:
        return Icons.emoji_events;
    }
  }

  // Educational Content Category Colors
  static Color getContentCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental science':
        return Colors.green;
      case 'lifestyle':
        return Colors.blue;
      case 'energy':
        return Colors.orange;
      case 'waste management':
        return Colors.brown;
      case 'marine biology':
        return Colors.cyan;
      case 'architecture':
        return Colors.indigo;
      case 'economics':
        return Colors.teal;
      case 'urban planning':
        return Colors.deepPurple;
      case 'agriculture':
        return Colors.lightGreen;
      default:
        return Colors.grey;
    }
  }

  // Educational Content Category Icons
  static IconData getContentCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental science':
        return Icons.science;
      case 'lifestyle':
        return Icons.person;
      case 'energy':
        return Icons.electric_bolt;
      case 'waste management':
        return Icons.delete;
      case 'marine biology':
        return Icons.water;
      case 'architecture':
        return Icons.architecture;
      case 'economics':
        return Icons.trending_up;
      case 'urban planning':
        return Icons.location_city;
      case 'agriculture':
        return Icons.agriculture;
      default:
        return Icons.article;
    }
  }

  // Get all habit categories
  static List<String> getHabitCategories() {
    return ['Environmental', 'Health', 'Personal Development', 'Social', 'Custom'];
  }

  // Get all challenge categories
  static List<String> getChallengeCategories() {
    return ['Environmental', 'Health', 'Personal Development', 'Social', 'Fitness', 'Nutrition'];
  }

  // Get all educational content categories
  static List<String> getContentCategories() {
    return [
      'Environmental Science',
      'Lifestyle',
      'Energy',
      'Waste Management',
      'Marine Biology',
      'Architecture',
      'Economics',
      'Urban Planning',
      'Agriculture'
    ];
  }

  // Get all event categories
  static List<EventCategory> getEventCategories() {
    return EventCategory.values;
  }

  // Get difficulty level color
  static Color getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'beginner':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'intermediate':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Get difficulty level icon
  static IconData getDifficultyIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
      case 'beginner':
        return Icons.sentiment_satisfied;
      case 'medium':
      case 'intermediate':
        return Icons.sentiment_neutral;
      case 'hard':
      case 'advanced':
        return Icons.sentiment_dissatisfied;
      default:
        return Icons.help;
    }
  }

  // Get points color based on amount
  static Color getPointsColor(int points) {
    if (points >= 1000) return Colors.purple;
    if (points >= 500) return Colors.orange;
    if (points >= 100) return Colors.blue;
    if (points >= 50) return Colors.green;
    return Colors.grey;
  }

  // Get streak color based on count
  static Color getStreakColor(int streak) {
    if (streak >= 100) return Colors.purple;
    if (streak >= 30) return Colors.orange;
    if (streak >= 7) return Colors.blue;
    if (streak >= 3) return Colors.green;
    return Colors.grey;
  }

  // Format category name for display
  static String formatCategoryName(String category) {
    return category.split(' ').map((word) => 
      word[0].toUpperCase() + word.substring(1).toLowerCase()
    ).join(' ');
  }

  // Get category description
  static String getCategoryDescription(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return 'Habits that help protect the environment and reduce your ecological footprint.';
      case 'health':
        return 'Habits that improve your physical and mental well-being.';
      case 'personal development':
        return 'Habits that help you grow and develop as a person.';
      case 'social':
        return 'Habits that improve your relationships and community involvement.';
      case 'custom':
        return 'Your own personalized habits and goals.';
      default:
        return 'Habits in this category.';
    }
  }
} 