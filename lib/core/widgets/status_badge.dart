import 'package:flutter/material.dart';
import 'package:mindspace/core/models/task_model.dart';

class StatusBadge extends StatelessWidget {
  final TaskStatus status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (status) {
      case TaskStatus.inbox:
        statusColor = Colors.blue;
        statusIcon = Icons.inbox;
        statusLabel = 'Inbox';
        break;
      case TaskStatus.todo:
        statusColor = theme.colorScheme.primary;
        statusIcon = Icons.list_alt;
        statusLabel = 'Todo';
        break;
      case TaskStatus.inProgress:
        statusColor = Colors.orange;
        statusIcon = Icons.pending_actions;
        statusLabel = 'In Progress';
        break;
      case TaskStatus.waiting:
        statusColor = Colors.amber;
        statusIcon = Icons.hourglass_empty;
        statusLabel = 'Waiting';
        break;
      case TaskStatus.completed:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_outline;
        statusLabel = 'Completed';
        break;
      case TaskStatus.cancelled:
        statusColor = Colors.red;
        statusIcon = Icons.cancel_outlined;
        statusLabel = 'Cancelled';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, size: 14, color: statusColor),
          const SizedBox(width: 4),
          Text(
            statusLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: statusColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
