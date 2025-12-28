import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/reward_service.dart';
import '../../models/reward_model.dart';

class MerchandiseItem {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final int pointsCost;
  final String category;
  final bool isAvailable;

  MerchandiseItem({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.pointsCost,
    required this.category,
    this.isAvailable = true,
  });
}

class MerchandiseStoreScreen extends StatefulWidget {
  const MerchandiseStoreScreen({Key? key}) : super(key: key);

  @override
  State<MerchandiseStoreScreen> createState() => _MerchandiseStoreScreenState();
}

class _MerchandiseStoreScreenState extends State<MerchandiseStoreScreen> {
  String _selectedCategory = 'All';
  bool _isLoading = false;

  final List<String> _categories = [
    'All',
    'Clothing',
    'Accessories',
    'Home & Garden',
    'Books & Media',
    'Eco-Friendly Products',
  ];

  @override
  void initState() {
    super.initState();
    final rewardService = Provider.of<RewardService>(context, listen: false);
    rewardService.loadMerchandise();
  }

  List<MerchandiseModel> _filteredItems(RewardService rewardService) {
    if (_selectedCategory == 'All') {
      return rewardService.merchandise;
    }
    return rewardService.merchandise.where((item) => item.category == _selectedCategory).toList();
  }

  Future<void> _purchaseItem(MerchandiseModel item) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final rewardService = Provider.of<RewardService>(context, listen: false);
    final user = authService.currentUser;

    if (user == null) return;

    if (user.points < item.pointsRequired) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Insufficient points. You need ${item.pointsRequired - user.points} more points.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await rewardService.purchaseMerchandise(user.id, item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully purchased ${item.name}!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error purchasing item: ${e.toString()}'),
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
    final authService = Provider.of<AuthService>(context);
    final rewardService = Provider.of<RewardService>(context);
    final user = authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchandise Store'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.stars, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${user?.points ?? 0}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
      body: rewardService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : rewardService.error != null
              ? Center(child: Text('Error: ${rewardService.error}', style: TextStyle(color: Colors.red)))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        items: _categories.map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        )).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedCategory = val!;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: _filteredItems(rewardService).isEmpty
                          ? const Center(child: Text('No merchandise available.'))
                          : GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 0.7,
                              ),
                              itemCount: _filteredItems(rewardService).length,
                              itemBuilder: (context, index) {
                                final item = _filteredItems(rewardService)[index];
                                return Card(
                                  elevation: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: Image.network(
                                          item.imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.image, size: 48),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                            const SizedBox(height: 4),
                                            Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                                            const SizedBox(height: 8),
                                            Text('Points: ${item.pointsRequired}', style: const TextStyle(color: Colors.green)),
                                            const SizedBox(height: 8),
                                            ElevatedButton(
                                              onPressed: _isLoading ? null : () => _purchaseItem(item),
                                              child: _isLoading ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Redeem'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
} 