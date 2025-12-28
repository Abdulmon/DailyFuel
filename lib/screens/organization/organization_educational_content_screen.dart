import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dailyfuel_fyp/services/educational_content_service.dart';
import 'package:dailyfuel_fyp/services/auth_service.dart';
import 'package:dailyfuel_fyp/screens/organization/add_educational_content_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrganizationEducationalContentScreen extends StatefulWidget {
  const OrganizationEducationalContentScreen({Key? key}) : super(key: key);

  @override
  State<OrganizationEducationalContentScreen> createState() => _OrganizationEducationalContentScreenState();
}

class _OrganizationEducationalContentScreenState extends State<OrganizationEducationalContentScreen> {
  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    final contentService = Provider.of<EducationalContentService>(context, listen: false);
    final orgId = authService.currentUser!.id;
    print('Current org user ID: $orgId');
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Educational Content'),
      ),
      body: FutureBuilder<List<EducationalContent>>(
        future: contentService.fetchContentByCreator(orgId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error loading content'));
          }
          final contentList = snapshot.data ?? [];
          if (contentList.isEmpty) {
            return const Center(child: Text('No educational content created yet.'));
          }
          return RefreshIndicator(
            onRefresh: () async { setState(() {}); },
            child: ListView.builder(
              itemCount: contentList.length,
              itemBuilder: (context, index) {
                final content = contentList[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(content.title),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(content.description),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // Reads
                            FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              future: FirebaseFirestore.instance
                                  .collection('users')
                                  .where('articlesRead', arrayContains: content.id)
                                  .get(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const SizedBox(width: 60, height: 16, child: LinearProgressIndicator());
                                }
                                final readCount = snapshot.data?.docs.length ?? 0;
                                return Row(
                                  children: [
                                    const Icon(Icons.visibility, size: 16, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text('$readCount reads', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(width: 16),
                            // Ratings
                            const Icon(Icons.star, size: 16, color: Colors.amber),
                            const SizedBox(width: 3),
                            Text(
                              content.averageRating.toStringAsFixed(1),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${content.totalRatings} ratings)',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          tooltip: 'Edit',
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddEducationalContentScreen(
                                  contentToEdit: content,
                                ),
                              ),
                            );
                            if (result == true) setState(() {});
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: 'Delete',
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete Content'),
                                content: const Text('Are you sure you want to delete this content? This action cannot be undone.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              final contentService = Provider.of<EducationalContentService>(context, listen: false);
                              await contentService.deleteContent(content.id);
                              setState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
} 