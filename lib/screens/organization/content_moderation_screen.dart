import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dailyfuel_fyp/services/educational_content_service.dart';

class ContentModerationScreen extends StatefulWidget {
  const ContentModerationScreen({Key? key}) : super(key: key);

  @override
  State<ContentModerationScreen> createState() => _ContentModerationScreenState();
}

class _ContentModerationScreenState extends State<ContentModerationScreen> {
  bool _isLoading = false;
  List<EducationalContent> _pendingContent = [];

  @override
  void initState() {
    super.initState();
    _loadPendingContent();
  }

  Future<void> _loadPendingContent() async {
    setState(() => _isLoading = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('educational_content')
          .where('isPublished', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .get();
      setState(() {
        _pendingContent = snapshot.docs
            .map((doc) => EducationalContent.fromMap(doc.data()).copyWith(id: doc.id))
            .toList();
      });
    } catch (e) {
      setState(() => _pendingContent = []);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveContent(EducationalContent content) async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('educational_content')
          .doc(content.id)
          .update({'isPublished': true});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Content approved!'), backgroundColor: Colors.green),
        );
        _loadPendingContent();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to approve: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _rejectContent(EducationalContent content) async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('educational_content')
          .doc(content.id)
          .delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Content rejected and removed.'), backgroundColor: Colors.orange),
        );
        _loadPendingContent();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reject: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Content Moderation')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pendingContent.isEmpty
              ? const Center(child: Text('No content pending moderation.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _pendingContent.length,
                  itemBuilder: (context, index) {
                    final content = _pendingContent[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(content.title, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 8),
                            Text(content.description),
                            const SizedBox(height: 8),
                            Text('Category: ${content.category}'),
                            Text('Difficulty: ${content.difficulty}'),
                            Text('By: ${content.createdBy}'),
                            const SizedBox(height: 8),
                            Text(content.content, maxLines: 5, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _isLoading ? null : () => _approveContent(content),
                                  icon: const Icon(Icons.check),
                                  label: const Text('Approve'),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                ),
                                const SizedBox(width: 16),
                                ElevatedButton.icon(
                                  onPressed: _isLoading ? null : () => _rejectContent(content),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Reject'),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
} 