import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/educational_content_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class AddEducationalContentScreen extends StatefulWidget {
  final EducationalContent? contentToEdit;
  const AddEducationalContentScreen({Key? key, this.contentToEdit}) : super(key: key);

  @override
  State<AddEducationalContentScreen> createState() => _AddEducationalContentScreenState();
}

class _AddEducationalContentScreenState extends State<AddEducationalContentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contentController = TextEditingController();
  final _tagsController = TextEditingController();
  String _selectedCategory = 'Environmental Science';
  String _selectedDifficulty = 'beginner';
  XFile? _selectedImage;
  bool _isLoading = false;
  bool _isFeatured = false;
  bool _isEditMode = false;
  String? _editingContentId;

  final List<String> _categories = [
    'Environmental Science',
    'Waste Management',
    'Urban Planning',
    'Agriculture',
    'Lifestyle',
    'Energy',
    'Health',
    'Other',
  ];
  final List<String> _difficulties = [
    'beginner',
    'intermediate',
    'advanced',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.contentToEdit != null) {
      final c = widget.contentToEdit!;
      _isEditMode = true;
      _editingContentId = c.id;
      _titleController.text = c.title;
      _descriptionController.text = c.description;
      _contentController.text = c.content;
      _tagsController.text = c.tags.join(', ');
      _selectedCategory = c.category;
      _selectedDifficulty = c.difficulty;
      _isFeatured = c.isFeatured;
      // Image is not pre-filled for simplicity
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<String?> _uploadImage(XFile image) async {
    try {
      final fileName = image.name;
      final ref = FirebaseStorage.instance.ref().child('educational_content_images/$fileName');
      await ref.putData(await image.readAsBytes());
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final contentService = Provider.of<EducationalContentService>(context, listen: false);
      final user = authService.currentUser!;
      String? imageUrl;
      if (_selectedImage != null) {
        imageUrl = await _uploadImage(_selectedImage!);
      } else if (_isEditMode && widget.contentToEdit != null) {
        imageUrl = widget.contentToEdit!.imageUrl;
      }
      final tags = _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList();
      final content = EducationalContent(
        id: _isEditMode ? _editingContentId ?? '' : '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        difficulty: _selectedDifficulty,
        content: _contentController.text.trim(),
        imageUrl: imageUrl ?? '',
        createdAt: _isEditMode && widget.contentToEdit != null ? widget.contentToEdit!.createdAt : DateTime.now(),
        createdBy: user.id,
        createdByName: user.name,
        averageRating: _isEditMode && widget.contentToEdit != null ? widget.contentToEdit!.averageRating : 0.0,
        totalRatings: _isEditMode && widget.contentToEdit != null ? widget.contentToEdit!.totalRatings : 0,
        tags: tags,
        isPublished: _isEditMode && widget.contentToEdit != null ? widget.contentToEdit!.isPublished : false,
        isFeatured: _isFeatured,
      );
      if (_isEditMode) {
        await contentService.updateContent(content);
      } else {
        await contentService.addContent(content);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEditMode ? 'Content updated!' : 'Content submitted for review!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _selectedImage = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? 'Edit Educational Content' : 'Add Educational Content')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                validator: (v) => v == null || v.isEmpty ? 'Enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                maxLines: 3,
                validator: (v) => v == null || v.isEmpty ? 'Enter a description' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedDifficulty,
                items: _difficulties.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) => setState(() => _selectedDifficulty = v!),
                decoration: const InputDecoration(labelText: 'Difficulty', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(labelText: 'Content', border: OutlineInputBorder()),
                maxLines: 8,
                validator: (v) => v == null || v.isEmpty ? 'Enter the content' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tagsController,
                decoration: const InputDecoration(labelText: 'Tags (comma separated)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              Text('Image (optional)', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: _selectedImage != null
                    ? Image.file(File(_selectedImage!.path), height: 150, fit: BoxFit.cover)
                    : Container(
                        height: 150,
                        color: Colors.grey[200],
                        child: const Center(child: Icon(Icons.add_a_photo, size: 40, color: Colors.grey)),
                      ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Switch(
                    value: _isFeatured,
                    onChanged: (val) => setState(() => _isFeatured = val),
                  ),
                  const SizedBox(width: 8),
                  const Text('Feature this content'),
                ],
              ),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Submit for Review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 