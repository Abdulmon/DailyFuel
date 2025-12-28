import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/reward_model.dart';

class BadgeUnlockPopup extends StatelessWidget {
  final BadgeModel badge;
  final VoidCallback? onDismiss;

  const BadgeUnlockPopup({
    Key? key,
    required this.badge,
    this.onDismiss,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _getBadgeColor(badge.category).withOpacity(0.9),
              _getBadgeColor(badge.category).withOpacity(0.7),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background pattern
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CustomPaint(
                  painter: BadgePatternPainter(_getBadgeColor(badge.category)),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  // Badge icon
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      _getBadgeIcon(badge.category),
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Badge info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.emoji_events,
                              color: Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Badge Unlocked!',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          badge.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          badge.description,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 14,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Close button
                  IconButton(
                    onPressed: onDismiss,
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getBadgeColor(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Colors.green;
      case 'health':
        return Colors.red;
      case 'social':
        return Colors.blue;
      case 'achievement':
        return Colors.purple;
      case 'beginner':
        return Colors.orange;
      case 'streak':
        return Colors.amber;
      case 'challenges':
        return Colors.indigo;
      case 'points':
        return Colors.pink;
      case 'community':
        return Colors.cyan;
      default:
        return Colors.teal;
    }
  }

  IconData _getBadgeIcon(String category) {
    switch (category.toLowerCase()) {
      case 'environmental':
        return Icons.eco;
      case 'health':
        return Icons.favorite;
      case 'social':
        return Icons.people;
      case 'achievement':
        return Icons.emoji_events;
      case 'beginner':
        return Icons.play_arrow;
      case 'streak':
        return Icons.local_fire_department;
      case 'challenges':
        return Icons.emoji_events;
      case 'points':
        return Icons.stars;
      case 'community':
        return Icons.groups;
      default:
        return Icons.stars;
    }
  }
}

class BadgePatternPainter extends CustomPainter {
  final Color color;

  BadgePatternPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1;

    // Draw diagonal lines pattern
    for (int i = 0; i < size.width + size.height; i += 20) {
      canvas.drawLine(
        Offset(i.toDouble(), 0),
        Offset(0, i.toDouble()),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 