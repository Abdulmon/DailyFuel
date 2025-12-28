import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';

class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({Key? key}) : super(key: key);

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  final _formKey = GlobalKey<FormState>();
  late UserModel _user;
  bool _isLoading = false;

  // Personalization preferences
  List<String> _selectedInterests = [];
  List<String> _selectedGoals = [];
  String _experienceLevel = 'Beginner';
  String _preferredContentType = 'Articles';
  int _dailyGoalMinutes = 30;
  bool _enableNotifications = true;
  bool _enableReminders = true;
  bool _enableProgressSharing = false;

  final List<String> _availableInterests = [
    'Climate Change',
    'Waste Reduction',
    'Energy Conservation',
    'Water Conservation',
    'Sustainable Transportation',
    'Green Building',
    'Biodiversity',
    'Ocean Conservation',
    'Forest Conservation',
    'Air Quality',
    'Sustainable Food',
    'Renewable Energy',
  ];

  final List<String> _availableGoals = [
    'Reduce Carbon Footprint',
    'Zero Waste Lifestyle',
    'Energy Efficiency',
    'Water Conservation',
    'Sustainable Transportation',
    'Support Local Environmental Projects',
    'Educate Others',
    'Volunteer for Environmental Causes',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserPreferences();
  }

  void _loadUserPreferences() {
    final authService = Provider.of<AuthService>(context, listen: false);
    _user = authService.currentUser!;
    
    // Load existing preferences if available
    _selectedInterests = _user.interests ?? [];
    _selectedGoals = _user.goals ?? [];
    _experienceLevel = _user.experienceLevel ?? 'Beginner';
    _preferredContentType = _user.preferredContentType ?? 'Articles';
    _dailyGoalMinutes = _user.dailyGoalMinutes ?? 30;
    _enableNotifications = _user.enableNotifications ?? true;
    _enableReminders = _user.enableReminders ?? true;
    _enableProgressSharing = _user.enableProgressSharing ?? false;
  }

  Future<void> _savePreferences() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      
      // Update user preferences
      await authService.updateUserPreferences(
        interests: _selectedInterests,
        goals: _selectedGoals,
        experienceLevel: _experienceLevel,
        preferredContentType: _preferredContentType,
        dailyGoalMinutes: _dailyGoalMinutes,
        enableNotifications: _enableNotifications,
        enableReminders: _enableReminders,
        enableProgressSharing: _enableProgressSharing,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Preferences saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving preferences: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personalization'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('Environmental Interests'),
                    _buildInterestSelector(),
                    const SizedBox(height: 24),
                    
                    _buildSectionHeader('Personal Goals'),
                    _buildGoalSelector(),
                    const SizedBox(height: 24),
                    
                    _buildSectionHeader('Experience Level'),
                    _buildExperienceSelector(),
                    const SizedBox(height: 24),
                    
                    _buildSectionHeader('Content Preferences'),
                    _buildContentPreferences(),
                    const SizedBox(height: 24),
                    
                    _buildSectionHeader('Daily Goals'),
                    _buildDailyGoals(),
                    const SizedBox(height: 24),
                    
                    _buildSectionHeader('Notifications & Privacy (Beta)'),
                    _buildNotificationSettings(),
                    const SizedBox(height: 32),
                    
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _savePreferences,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'Save Preferences',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.green,
        ),
      ),
    );
  }

  Widget _buildInterestSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _availableInterests.map((interest) {
        final isSelected = _selectedInterests.contains(interest);
        return FilterChip(
          label: Text(interest),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                if (_selectedInterests.length < 5) {
                  _selectedInterests.add(interest);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You can select up to 5 interests'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              } else {
                _selectedInterests.remove(interest);
              }
            });
          },
          selectedColor: Colors.green.withOpacity(0.3),
          checkmarkColor: Colors.green,
        );
      }).toList(),
    );
  }

  Widget _buildGoalSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _availableGoals.map((goal) {
        final isSelected = _selectedGoals.contains(goal);
        return FilterChip(
          label: Text(goal),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                if (_selectedGoals.length < 3) {
                  _selectedGoals.add(goal);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You can select up to 3 goals'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              } else {
                _selectedGoals.remove(goal);
              }
            });
          },
          selectedColor: Colors.green.withOpacity(0.3),
          checkmarkColor: Colors.green,
        );
      }).toList(),
    );
  }

  Widget _buildExperienceSelector() {
    return DropdownButtonFormField<String>(
      value: _experienceLevel,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        labelText: 'Experience Level',
      ),
      items: ['Beginner', 'Intermediate', 'Advanced'].map((level) {
        return DropdownMenuItem(
          value: level,
          child: Text(level),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _experienceLevel = value!;
        });
      },
    );
  }

  Widget _buildContentPreferences() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _preferredContentType,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Preferred Content Type',
          ),
          items: ['Articles', 'Videos', 'Infographics', 'Podcasts'].map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(type),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _preferredContentType = value!;
            });
          },
        ),
      ],
    );
  }

  Widget _buildDailyGoals() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Daily Goal: $_dailyGoalMinutes minutes'),
        Slider(
          value: _dailyGoalMinutes.toDouble(),
          min: 5,
          max: 120,
          divisions: 23,
          label: '$_dailyGoalMinutes minutes',
          onChanged: (value) {
            setState(() {
              _dailyGoalMinutes = value.round();
            });
          },
        ),
      ],
    );
  }

  Widget _buildNotificationSettings() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Enable Notifications'),
          subtitle: const Text('Receive updates about challenges and events'),
          value: _enableNotifications,
          onChanged: (value) {
            setState(() {
              _enableNotifications = value;
            });
          },
        ),
        SwitchListTile(
          title: const Text('Daily Reminders'),
          subtitle: const Text('Get reminded to complete your habits'),
          value: _enableReminders,
          onChanged: (value) {
            setState(() {
              _enableReminders = value;
            });
          },
        ),
        SwitchListTile(
          title: const Text('Share Progress'),
          subtitle: const Text('Allow others to see your achievements'),
          value: _enableProgressSharing,
          onChanged: (value) {
            setState(() {
              _enableProgressSharing = value;
            });
          },
        ),
      ],
    );
  }
} 