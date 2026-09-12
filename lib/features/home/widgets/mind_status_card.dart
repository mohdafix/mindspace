import 'package:flutter/material.dart';
import 'package:mindspace/core/widgets/app_card.dart';

class MindStatusCard extends StatelessWidget {
  final int taskCount;
  final int followUpCount;
  final int waitingCount;
  final VoidCallback? onTap;

  const MindStatusCard({
    super.key,
    required this.taskCount,
    required this.followUpCount,
    required this.waitingCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return AppCard(
      onTap: onTap,
      borderColor: primary.withAlpha(77), // 0.3 * 255 ≈ 77
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primary.withAlpha(51), // 0.2 * 255 ≈ 51
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.psychology_rounded,
              color: primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mind Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$taskCount Tasks · $followUpCount Follow-ups · $waitingCount Waiting',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: Colors.white54,
          ),
        ],
      ),
    );
  }
}
