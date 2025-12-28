import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/challenge_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/models/challenge_model.dart';
import 'package:intl/intl.dart';

class CreateChallengeScreen extends StatefulWidget {
  final ChallengeModel? challengeToEdit;

  const CreateChallengeScreen({Key? key, this.challengeToEdit})
      : super(key: key);

  @override
  State<CreateChallengeScreen> createState() => _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends State<CreateChallengeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedCategory = 'Environmental';
  String _selectedDifficulty = 'medium';
  String _selectedStatus = 'draft';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  int _targetCompletions = 10;
  int _pointsReward = 50;

  final List<String> _categories = [
    'Environmental',
    'Health',
    'Social',
    'Personal Development'
  ];
  final List<String> _difficulties = ['easy', 'medium', 'hard'];
  final List<String> _statuses = ['draft', 'active'];
  List<String> _effectiveStatuses = ['draft', 'active'];

  bool _isLoading = false;
  bool _isReadOnly = false;

  @override
  void initState() {
    super.initState();
    if (widget.challengeToEdit != null) {
      _loadChallengeData();
    }
    // After loading challenge data, ensure status is in the dropdown
    if (!_statuses.contains(_selectedStatus)) {
      _effectiveStatuses = List<String>.from(_statuses);
      _effectiveStatuses.add(_selectedStatus);
    } else {
      _effectiveStatuses = List<String>.from(_statuses);
    }
    if (_selectedStatus == 'completed') {
      _isReadOnly = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _loadChallengeData() {
    final challenge = widget.challengeToEdit!;
    _titleController.text = challenge.title;
    _descriptionController.text = challenge.description;
    _selectedCategory = challenge.category;
    _selectedDifficulty = challenge.difficulty;
    _selectedStatus = challenge.status;
    _startDate = challenge.startDate;
    _endDate = challenge.endDate;
    _targetCompletions = challenge.targetCompletions;
    _pointsReward = challenge.pointsReward;
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate.add(const Duration(days: 7));
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _saveChallenge() async {
    if (_formKey.currentState?.validate() ?? false) {
      // Additional validation: Check if remaining days > required completions
      final daysRemaining = _endDate.difference(_startDate).inDays;
      if (daysRemaining < _targetCompletions) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Challenge duration (${daysRemaining} days) must be at least ${_targetCompletions} days to allow ${_targetCompletions} completions.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final authService = Provider.of<AuthService>(context, listen: false);
        final challengeService =
            Provider.of<ChallengeService>(context, listen: false);

        final challenge = ChallengeModel(
          id: widget.challengeToEdit?.id ?? '',
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          difficulty: _selectedDifficulty,
          startDate: _startDate,
          endDate: _endDate,
          targetCompletions: _targetCompletions,
          pointsReward: _pointsReward,
          habitIds: widget.challengeToEdit != null
              ? [widget.challengeToEdit!.id]
              : [], // Will be updated after creation
          createdBy: authService.currentUser!.id,
          organizationId: authService.currentUser!.id,
          participants: widget.challengeToEdit?.participants ?? [],
          leaderboard: widget.challengeToEdit?.leaderboard ?? {},
          currentCompletions: widget.challengeToEdit?.currentCompletions ?? 0,
          status: _selectedStatus,
          isActive: _selectedStatus ==
              'active', // Always true when status is 'active'
          createdAt: widget.challengeToEdit?.createdAt,
        );

        if (widget.challengeToEdit != null) {
          await challengeService.updateChallenge(challenge);
        } else {
          await challengeService.createChallenge(challenge);
        }

        if (!mounted) return;

        Navigator.of(context).pop();
        // Refresh the challenge management screen
        if (Navigator.canPop(context)) {
          Navigator.pop(context); // Go back to management screen
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.challengeToEdit != null
                ? 'Challenge updated successfully!'
                : 'Challenge created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save challenge: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.challengeToEdit != null
            ? 'Edit Challenge'
            : 'Create Challenge'),
        actions: [
          if (!_isLoading && !_isReadOnly)
            TextButton(
              onPressed: _saveChallenge,
              child: const Text('Save'),
            ),
        ],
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
                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Challenge Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a challenge title';
                        }
                        return null;
                      },
                      enabled: !_isReadOnly,
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        prefixIcon: Icon(Icons.description),
                      ),
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a description';
                        }
                        return null;
                      },
                      enabled: !_isReadOnly,
                    ),
                    const SizedBox(height: 16),

                    // Category and Difficulty
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              prefixIcon: Icon(Icons.category),
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem(
                                value: category,
                                child: Text(
                                  category,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: _isReadOnly
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedCategory = value;
                                      });
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedDifficulty,
                            decoration: const InputDecoration(
                              labelText: 'Difficulty',
                              prefixIcon: Icon(Icons.trending_up),
                            ),
                            items: _difficulties.map((difficulty) {
                              return DropdownMenuItem(
                                value: difficulty,
                                child: Text(difficulty),
                              );
                            }).toList(),
                            onChanged: _isReadOnly
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedDifficulty = value;
                                      });
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Status
                    DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.visibility),
                      ),
                      items: _effectiveStatuses.map((status) {
                        String label = status == 'draft'
                            ? 'Draft'
                            : status == 'active'
                                ? 'Active'
                                : status[0].toUpperCase() + status.substring(1);
                        return DropdownMenuItem(
                          value: status,
                          child: Text(label),
                        );
                      }).toList(),
                      onChanged: _isReadOnly
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedStatus = value;
                                });
                              }
                            },
                      disabledHint: Text(
                        _selectedStatus[0].toUpperCase() + _selectedStatus.substring(1),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                    // Help text for status
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _selectedStatus == 'draft'
                            ? 'Draft: Challenge is saved but not visible to users. Publish it later to make it active.'
                            : 'Active: Challenge is visible to all users and they can join immediately.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Date Range
                    Row(
                      children: [
                        Expanded(
                          child: ListTile(
                            title: const Text('Start Date'),
                            subtitle: Text(
                                DateFormat('MMM dd, yyyy').format(_startDate)),
                            leading: const Icon(Icons.calendar_today),
                            onTap: _isReadOnly ? null : () => _selectDate(context, true),
                          ),
                        ),
                        Expanded(
                          child: ListTile(
                            title: const Text('End Date'),
                            subtitle: Text(
                                DateFormat('MMM dd, yyyy').format(_endDate)),
                            leading: const Icon(Icons.calendar_today),
                            onTap: _isReadOnly ? null : () => _selectDate(context, false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Target and Points
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: _targetCompletions.toString(),
                            decoration: const InputDecoration(
                              labelText: 'Target Completions',
                              prefixIcon: Icon(Icons.flag),
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (value) {
                              _targetCompletions = int.tryParse(value) ?? 10;
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter target completions';
                              }
                              final num = int.tryParse(value);
                              if (num == null || num <= 0) {
                                return 'Please enter a valid number';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            initialValue: _pointsReward.toString(),
                            decoration: const InputDecoration(
                              labelText: 'Points Reward',
                              prefixIcon: Icon(Icons.stars),
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (value) {
                              _pointsReward = int.tryParse(value) ?? 50;
                            },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter points reward';
                              }
                              final num = int.tryParse(value);
                              if (num == null || num <= 0) {
                                return 'Please enter a valid number';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveChallenge,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(widget.challengeToEdit != null
                                ? 'Update Challenge'
                                : 'Create Challenge'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
