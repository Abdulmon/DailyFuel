# DailyFuel - Environmental Habit Tracker

A comprehensive mobile application designed to help users build sustainable habits while engaging with environmental organizations and community challenges. Built with Flutter for Android and iOS platforms.

## 🌟 Features

### For Users
- **Authentication**: Email/password and social media login (Google)
- **Habit Tracking**: Track daily habits with streak counting, progress visualization, and analytics
- **Predefined & Custom Habit Library**: 50+ environmental, health, social, and personal development habits with difficulty ratings; users can add custom habits
- **Personalization Algorithm**: AI-driven, hybrid (collaborative + content-based) habit recommendations based on user behavior, preferences, and completion patterns
- **Community Challenges**: Join or create environmental challenges with real-time leaderboards, progress tracking, and rewards
- **Points & Rewards System**: Earn points for completed habits and challenges, unlock badges, and redeem eco-friendly merchandise
- **Educational Content**: Access and rate education articles and resources, with category/tag filtering and recommendations
- **Event Participation**: Discover, join, and comment on local events
- **Progress Insights**: Detailed analytics, streaks, category breakdowns, and personalized insights
- **Social Features**: Social feed for sharing achievements, habits, and events; like and comment on posts (feature in beta/coming soon)
- **Theme Support**: Light, dark, and system theme modes with quick toggle
- **Personalization Settings**: User onboarding, interests, goals, notification/reminder preferences

### For Organizations
- **Authentication**: Email/password
- **Event Management**: Create, edit, and manage environmental events
- **Content Contribution**: Share educational articles, guides, and resources
- **Analytics Dashboard**: Track event participation, content engagement, and organization performance
- **Local Event Discovery**: Help users find nearby environmental activities
- **Organization Profiles**: Verified organization profiles with ratings, certifications, and analytics
- **Content Moderation**: Manage and moderate user-generated content and comments
- **Organization Content**: Publish, feature, and analyze organization-specific educational content

## 🏗️ Architecture  

### Technology Stack
- **Frontend**: Flutter (Dart)
- **Backend**: Firebase
  - Authentication: Firebase Auth
  - Database: Cloud Firestore
  - Storage: Firebase Storage
  - Analytics: Firebase Analytics
- **State Management**: Provider Pattern
- **UI Framework**: Material Design 3

### Project Structure
```
dailyfuel_fyp/
├── lib/
│   ├── firebase_options.dart                # Firebase config (auto-generated)
│   ├── main.dart                            # App entry point, providers, Firebase init
│   ├── models/
│   │   ├── challenge_model.dart             # Data model for community challenges, PredefinedChallenges
│   │   ├── event_model.dart                 # Data model for events, EventCategory, ParticipantEntry
│   │   ├── habit_model.dart                 # Data model for user habits (predefined/custom), PredefinedHabits
│   │   ├── organization_model.dart          # Data model for organizations, OrganizationContentModel
│   │   ├── reward_model.dart                # Data model for rewards, badges, merchandise, PredefinedBadges, PredefinedMerchandise
│   │   └── user_model.dart                  # Data model for user accounts, PointHistoryEntry
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── login_screen.dart            # User login UI
│   │   │   ├── register_screen.dart         # User registration UI
│   │   │   ├── reset_password_screen.dart   # Password reset UI
│   │   │   └── splash_screen.dart           # Splash/loading screen
│   │   ├── organization/
│   │   │   ├── add_educational_content_screen.dart # Add/edit org content UI
│   │   │   ├── analytics_dashboard_screen.dart     # Org analytics dashboard
│   │   │   ├── challenge_management_screen.dart    # Manage org challenges
│   │   │   ├── content_moderation_screen.dart      # Moderate org content
│   │   │   ├── create_challenge_screen.dart        # Create org challenge
│   │   │   ├── create_event_screen.dart            # Create org event
│   │   │   ├── event_details_screen.dart           # Org event details UI
│   │   │   ├── organization_educational_content_screen.dart # View org content
│   │   │   ├── organization_home_screen.dart       # Org dashboard/home
│   │   │   └── verification_screen.dart            # Org verification UI
│   │   ├── user/
│   │   │   ├── badges_screen.dart                  # User badge collection UI
│   │   │   ├── challenge_details_screen.dart       # Challenge details, progress, leaderboard
│   │   │   ├── challenges_screen.dart              # User challenge tabs (available, joined, completed)
│   │   │   ├── educational_content_detail_screen.dart # Educational article details
│   │   │   ├── educational_content_rating_screen.dart # Rate educational content
│   │   │   ├── educational_content_screen.dart      # Browse/search educational content
│   │   │   ├── event_details_screen.dart            # User event details UI
│   │   │   ├── events_screen.dart                   # Browse/join events
│   │   │   ├── habit_details_screen.dart            # Habit progress, stats, mark complete
│   │   │   ├── home_screen.dart                     # Main user dashboard (habit list, recommendations)
│   │   │   ├── insights_screen.dart                 # Analytics, progress, streaks, recommendations
│   │   │   ├── location_events_screen.dart          # Events by location
│   │   │   ├── merchandise_store_screen.dart        # Rewards store UI
│   │   │   ├── personalization_screen.dart          # User preferences, onboarding, AI settings
│   │   │   ├── profile_screen.dart                  # User profile, image, settings, feature shortcuts
│   │   │   ├── rewards_screen.dart                  # Points, badges, redemption, transaction history
│   │   │   └── social_features_screen.dart          # Social feed, posts, comments, likes (beta)
│   ├── services/
│   │   ├── auth_service.dart                        # Auth logic (login, register, user mgmt, social login)
│   │   ├── challenge_service.dart                   # Challenge logic, progress, expiry, rewards, CRUD
│   │   ├── educational_content_service.dart         # Educational content CRUD, likes, ratings, recommendations
│   │   ├── event_service.dart                       # Event CRUD, join/leave, attendance, analytics
│   │   ├── habit_service.dart                       # Habit CRUD, completion, streaks, points, hybrid recommendation algorithm, insights
│   │   ├── organization_service.dart                # Org CRUD, verification, content, analytics, moderation
│   │   └── reward_service.dart                      # Points, badges, store, redemption logic, badge unlocks
│   ├── utils/
│   │   ├── category_utils.dart                      # Category icons/colors, helpers, category/tag lists, difficulty/streak/points helpers
│   │   └── theme.dart                               # App theming, color schemes, ThemeService for toggling
│   ├── widgets/
│   │   ├── habit_card.dart                          # Habit display card widget (streaks, challenge indicator)
│   │   └── badge_unlock_popup.dart                  # Badge unlock popup widget (animated, themed)
├── android/                                         # Android platform code/config
│   └── ...
├── ios/                                             # iOS platform code/config
│   └── ...
├── assets/
│   ├── icons/                                       # App icons
│   └── images/                                      # App images
├── firebase.json                                    # Firebase CLI config
├── pubspec.yaml                                     # Flutter/Dart dependencies
├── pubspec.lock                                     # Locked dependency versions
├── analysis_options.yaml                            # Linter and analysis rules
├── README.md                                        # Project documentation
├── SOCIAL_LOGIN_SETUP.md                            # Social login setup guide
```

> **Note:** The hybrid personalization and recommendation algorithm is implemented in `lib/services/habit_service.dart` and leverages user behavior, preferences, and collaborative filtering.
> 
> **Note:** Social features (posts, likes, comments) are implemented in `lib/screens/user/social_features_screen.dart` and related models/services, currently in beta.
> 
> **Note:** Organization content and analytics are managed via `organization_model.dart`, `organization_service.dart`, and related screens.

> **Note:** All models (habits, challenges, events, organizations, rewards, users) are extensible and support additional metadata for future features.

## 🚀 Key Features Implementation

### 1. Predefined & Custom Habit System
- **50+ Environmental Habits**: Recycling, water conservation, energy saving, tree planting, solar energy, etc.
- **Health & Wellness Habits**: Exercise, nutrition, sleep, meditation, yoga, posture, breathing exercises
- **Social Impact Habits**: Community service, volunteering, education, empathy, active listening
- **Personal Development Habits**: Learning, goal setting, mindfulness, gratitude, journaling
- **Custom Habits**: Users can create and track their own habits
- **Difficulty Ratings**: 1-5 scale with estimated completion time
- **Category Tags**: Environmental, Health, Social, Personal Development, Custom
- **Tips & Metrics**: Each habit can include tips and environmental/health metrics

### 2. Personalization Algorithm
- **Hybrid Recommendation System**: Combines collaborative filtering (similar users) and content-based filtering (habit/category/tags)
- **User Behavior Analysis**: Tracks completion patterns, streaks, and preferences
- **Difficulty Progression**: Suggests increasingly challenging habits
- **Category Preferences**: Learns user's preferred habit categories
- **Success Rate Optimization**: Recommends habits with higher completion likelihood
- **Personalization Settings**: User can set interests, goals, experience level, and notification/reminder preferences

### 3. Community Challenges
- **Predefined & Custom Challenges**: Eco Warrior Week, Health Kick Month, Mindful Monday, Plastic Free Challenge, etc.
- **Real-time Leaderboards**: Track progress against other participants
- **Challenge Categories**: Environmental, Health, Social, Personal Development
- **Difficulty Levels**: Easy, Medium, Hard with appropriate rewards
- **Progress Tracking**: Visual progress indicators, completion statistics, and daily completions
- **Challenge Management**: Organizations can create, manage, and moderate challenges

### 4. Rewards System
- **Points System**: Earn points for habit completion, challenge participation, and event attendance
- **Badge Collection**: Unlock achievement badges for milestones (streaks, points, challenges, community)
- **Merchandise Store**: Redeem points for eco-friendly merchandise (water bottles, tote bags, yoga mats, etc.)
- **Transaction History**: Track all point earnings and redemptions
- **Achievement Unlocking**: Progressive badge system with descriptions and unlock popups

### 5. Educational Content
- **Environmental Articles**: Educational content about sustainability, health, and social impact
- **Content Categories**: Climate change, waste reduction, energy conservation, lifestyle, urban planning, etc.
- **Featured Content**: Curated high-quality educational resources
- **Content Rating**: User ratings and feedback system
- **Search & Filter**: Find content by category, tags, and popularity
- **Organization Content**: Organizations can publish and feature their own content

### 6. Organization Features
- **Event Management**: Create, edit, and manage environmental events
- **Content Contribution**: Share educational articles, guides, and resources
- **Analytics Dashboard**: Track event participation, content engagement, and organization performance
- **Local Event Discovery**: Help users find nearby environmental activities
- **Organization Verification**: Verified organization profiles with ratings, certifications, and analytics
- **Content Moderation**: Manage user-generated content and comments
- **Organization Content**: Publish, feature, and analyze organization-specific educational content

### 7. Social Features (Beta)
- **Social Feed**: Share achievements, habits, and event participation
- **Posts, Likes, Comments**: Users can post, like, and comment (feature in beta)
- **Community Engagement**: Connect with like-minded individuals

## 🔧 Setup Instructions

### Prerequisites
- Flutter SDK (>=3.5.0)
- Dart SDK (>=3.5.0)
- Android Studio / VS Code
- Firebase project setup

### Firebase Configuration
- **Authentication**: Email/password and social media (Google) authentication enabled
- **Firestore Rules**: Configured for secure data access
- **Storage**: Set up for image uploads and content storage
- **Analytics**: Enabled for user behavior tracking

## 📱 Supported Platforms
- **Android**: API level 21+ (Android 5.0+)
- **iOS**: iOS 12.0+

## 🔒 Security Features
- **Firebase Authentication**: Secure user authentication with multiple providers
- **Social Login Security**: OAuth 2.0 implementation for Google
- **Firestore Security Rules**: Role-based data access
- **Input Validation**: Comprehensive form validation
- **Error Handling**: Graceful error handling and user feedback
- **Data Encryption**: Firebase-managed data encryption

## 📊 Analytics & Insights
- **User Progress Tracking**: Detailed habit completion analytics
- **Streak Analysis**: Longest and current streak tracking
- **Category Performance**: Performance breakdown by habit category
- **Challenge Statistics**: Challenge participation and completion rates
- **Organization Analytics**: Event and content engagement metrics
- **Personalized Insights**: AI-driven recommendations and insights

## 🎨 UI/UX Features
- **Material Design 3**: Modern, accessible design system
- **Dark/Light Theme**: Manual theme switching with system, light, and dark modes
- **Responsive Design**: Optimized for various screen sizes
- **Accessibility**: Screen reader support and accessibility features
- **Smooth Animations**: Engaging micro-interactions and transitions
- **Navigation**: Streamlined 5-tab navigation with quick access to Events and Profile
- **Reusable Widgets**: Custom widgets for habits, badges, popups, etc.

## 🔄 State Management
- **Provider Pattern**: Efficient state management
- **Service Layer**: Centralized business logic, CRUD, and analytics
- **Real-time Updates**: Live data synchronization with Firebase
- **Offline Support**: Basic offline functionality with local caching

## 🧪 Testing
- **Unit Tests**: Core business logic testing (models, services)
- **Widget Tests**: UI component testing (widgets, screens)
- **Integration Tests**: End-to-end user flow testing
- **Firebase Testing**: Backend integration testing

## 📈 Performance Optimizations
- **Lazy Loading**: Efficient data loading and pagination
- **Image Optimization**: Compressed images and caching
- **Memory Management**: Proper disposal of resources
- **Network Optimization**: Efficient API calls and caching

## 🚀 Deployment
- **Android**: Google Play Store deployment ready
- **iOS**: App Store deployment ready
- **CI/CD**: Automated build and testing pipeline
- **Version Management**: Semantic versioning with changelog


## 🔮 Future Enhancements
- **Additional Social Login**: Apple Sign-In, Twitter, LinkedIn integration
- **Social Media Integration**: Share achievements on social platforms
- **Gamification**: More advanced gaming elements
- **AI Chatbot**: Environmental education assistant
- **AR Features**: Augmented reality habit tracking
- **Wearable Integration**: Smartwatch and fitness tracker support
- **Community Forums**: User discussion and support forums
- **Advanced Analytics**: Machine learning insights and predictions
- **More Engaging Icons**: Provide more engaging icons rather than the stock flutter icons.

---

**DailyFuel** - Empowering individuals to make sustainable choices through technology and community engagement, one step at a time.
