import 'package:flutter/material.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/widgets/app_card.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/tasks/widgets/pomodoro_timer_modal.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  final VoidCallback? onComplete;
  final bool showCheckbox;
  final bool isActionable;
  final VoidCallback? onEdit;
  final VoidCallback? onDefer;
  final VoidCallback? onDelete;
  final VoidCallback? onChangeDate;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.onComplete,
    this.showCheckbox = true,
    this.isActionable = false,
    this.onEdit,
    this.onDefer,
    this.onDelete,
    this.onChangeDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = task.status == TaskStatus.completed;
    final textColor = isCompleted ? AppColors.darkTextMuted : AppColors.darkTextPrimary;
    
    Color baseColor = AppColors.darkSurfaceLight;
    if (task.effectiveQuadrant == EisenhowerQuadrant.doFirst) baseColor = AppColors.matrixRedTint;
    if (task.effectiveQuadrant == EisenhowerQuadrant.schedule) baseColor = AppColors.matrixBlueTint;
    if (task.effectiveQuadrant == EisenhowerQuadrant.delegate) baseColor = AppColors.matrixYellowTint;
    if (task.effectiveQuadrant == EisenhowerQuadrant.eliminate) baseColor = AppColors.matrixPurpleTint;
    
    final cardColor = isCompleted ? baseColor.withValues(alpha: 0.4) : baseColor;

    return AppCard(
      onTap: onTap,
      color: cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showCheckbox)
                InkWell(
                  onTap: onComplete,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12.0, top: 2),
                    child: Icon(
                      isCompleted ? Icons.check_circle : Icons.circle_outlined,
                      color: isCompleted ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      size: 20,
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: textColor,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (task.description != null && task.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        task.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (task.priority == TaskPriority.high || task.priority == TaskPriority.urgent) ...[
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: _priorityColor(task.priority),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            task.priority.name.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: textColor.withValues(alpha: 0.7),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('·', style: TextStyle(color: textColor.withValues(alpha: 0.5))),
                          const SizedBox(width: 8),
                        ],
                        if (task.type != TaskType.task) ...[
                          Text(
                            task.type.name.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: textColor.withValues(alpha: 0.7),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (task.dueDate != null) ...[
                          Icon(Icons.calendar_today, size: 10, color: textColor.withValues(alpha: 0.7)),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(task.dueDate!),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: textColor.withValues(alpha: 0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (!isActionable)
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
            ],
          ),
          
          if (isActionable) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (!isCompleted)
                  ActionChip(
                    label: const Text('Complete'),
                    avatar: const Icon(Icons.check, size: 16),
                    onPressed: onComplete,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    labelStyle: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                    side: BorderSide.none,
                  ),
                const Spacer(),
                if (!isCompleted)
                  IconButton(
                    icon: Icon(Icons.play_arrow_outlined, color: theme.colorScheme.onSurfaceVariant),
                    onPressed: () => PomodoroTimerModal.show(context, task),
                    visualDensity: VisualDensity.compact,
                  ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz, color: theme.colorScheme.onSurfaceVariant),
                  onSelected: (val) {
                    if (val == 'edit') onEdit?.call();
                    if (val == 'defer') onDefer?.call();
                    if (val == 'delete') onDelete?.call();
                    if (val == 'date') onChangeDate?.call();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'date', child: Text('Change Date')),
                    const PopupMenuItem(value: 'defer', child: Text('Defer')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ]
        ],
      ),
    );
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent: return Colors.red;
      case TaskPriority.high: return Colors.redAccent;
      case TaskPriority.medium: return Colors.orangeAccent;
      case TaskPriority.low: return Colors.blueAccent;
    }
  }

  String _formatDate(DateTime date) {
    return "${date.month}/${date.day}/${date.year}";
  }
}
