import 'package:flutter/material.dart';
import 'package:mindspace/core/models/task_model.dart';

class PriorityBadge extends StatelessWidget {
  final TaskPriority priority;

  const PriorityBadge({
    super.key,
    required this.priority,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Color priorityColor;
    String label;

    switch (priority) {
      case TaskPriority.low:
        priorityColor = theme.colorScheme.onSurfaceVariant;
        label = 'Low';
        break;
      case TaskPriority.medium:
        priorityColor = Colors.blue;
        label = 'Medium';
        break;
      case TaskPriority.high:
        priorityColor = Colors.orange;
        label = 'High';
        break;
      case TaskPriority.urgent:
        priorityColor = Colors.red;
        label = 'Urgent';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: priorityColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: priorityColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: priorityColor,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: priorityColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
