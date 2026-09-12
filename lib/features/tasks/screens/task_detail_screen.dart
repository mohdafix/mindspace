import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class TaskDetailScreen extends ConsumerWidget {
  final String taskId;
  
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskByIdProvider(taskId));
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        title: const Text('Task Detail'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit task',
            onPressed: () {
              final task = taskAsync.valueOrNull;
              if (task != null) {
                context.push('/tasks/${task.id}/edit', extra: task);
              }
            },
          ),
        ],
      ),
      body: taskAsync.when(
        data: (task) {
          if (task == null) {
            return const Center(
              child: Text('Task not found', style: TextStyle(color: Colors.white)),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _Badge(
                      text: task.status.name.toUpperCase(),
                      color: task.status == TaskStatus.completed 
                          ? Colors.green 
                          : const Color(0xFF9D4EDD),
                    ),
                    const SizedBox(width: 8),
                    _Badge(
                      text: task.priority.name.toUpperCase(),
                      color: Colors.orange,
                    ),
                    if (task.repeat != RepeatRule.none) ...[
                      const SizedBox(width: 8),
                      _Badge(
                        text: task.repeat.name.toUpperCase(),
                        color: const Color(0xFF9D4EDD),
                      ),
                    ],
                    if (task.deferredCount > 0) ...[
                      const SizedBox(width: 8),
                      _Badge(
                        text: 'Deferred ×${task.deferredCount}',
                        color: Colors.orangeAccent,
                      ),
                    ],
                    if (task.tags.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      _Badge(
                        text: task.tags.first,
                        color: const Color(0xFF9D4EDD),
                      ),
                    ],
                  ],
                ),
                if (task.clientName != null || task.amount != null) ...[
                  const SizedBox(height: 20),
                  _buildInfoRow(Icons.person_outline, 'Client', task.clientName ?? '—'),
                  if (task.amount != null) ...[
                    const SizedBox(height: 8),
                    _buildInfoRow(Icons.currency_exchange, 'Amount', 'R ${task.amount!.toStringAsFixed(2)}'),
                  ],
                ],
                if (task.quoteStatus != QuoteStatus.none) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Quote lifecycle',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white54,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildQuoteStepper(context, ref, task, userId),
                ],
                const SizedBox(height: 24),
                if (task.description != null && task.description!.isNotEmpty) ...[
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    task.description!,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (task.dueDate != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, color: Colors.white54, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Due: ${task.dueDate!.year}-${task.dueDate!.month.toString().padLeft(2, '0')}-${task.dueDate!.day.toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
                Row(
                  children: [
                    if (task.status != TaskStatus.completed)
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (userId != null) {
                              final repeating = task.repeat != RepeatRule.none;
                              await ref.read(taskRepositoryProvider).completeTask(userId, taskId);
                              ref.invalidate(taskListProvider);
                              ref.invalidate(taskByIdProvider(taskId));
                              if (context.mounted) {
                                final isBill = task.type == TaskType.payment;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isBill
                                          ? repeating
                                              ? 'Paid — next ${task.repeat.name} bill scheduled'
                                              : 'Paid!'
                                          : repeating
                                              ? 'Completed — next ${task.repeat.name} scheduled'
                                              : 'Task completed!',
                                    ),
                                  ),
                                );
                                context.pop();
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                          task.type == TaskType.payment
                              ? 'Mark Paid'
                              : 'Complete',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        ),
                      ),
                    if (task.status != TaskStatus.completed)
                      const SizedBox(width: 16),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showDeleteDialog(context, ref, userId, taskId),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Color(0xFF9D4EDD)),
        ),
        error: (error, stack) => Center(
          child: Text('Error: $error', style: const TextStyle(color: Colors.red)),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF9D4EDD), size: 20),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(color: Colors.white54, fontSize: 15),
        ),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ],
    );
  }

  Widget _buildQuoteStepper(
    BuildContext context,
    WidgetRef ref,
    Task task,
    String? userId,
  ) {
    const steps = [
      (QuoteStatus.draft, 'Draft'),
      (QuoteStatus.sent, 'Sent'),
      (QuoteStatus.followUp, 'Follow up'),
      (QuoteStatus.won, 'Won'),
    ];
    const terminal = [(QuoteStatus.lost, 'Lost')];

    final activeIndex = steps.indexWhere((s) => s.$1 == task.quoteStatus);

    Widget chip(QuoteStatus status, String label, {bool fill = false}) {
      final active = task.quoteStatus == status;
      final color = status == QuoteStatus.won
          ? Colors.green
          : status == QuoteStatus.lost
              ? Colors.redAccent
              : const Color(0xFF9D4EDD);
      return GestureDetector(
        onTap: () async {
          if (userId == null || task.quoteStatus == status) return;
          await ref.read(taskRepositoryProvider).updateQuoteStatus(userId, task.id, status);
          ref.invalidate(taskByIdProvider(task.id));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: active ? color : const Color(0xFF12121A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: active ? color : (fill ? color : Colors.white24),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (active) ...[
                Icon(
                  status == QuoteStatus.won
                      ? Icons.check_circle
                      : status == QuoteStatus.lost
                          ? Icons.cancel
                          : Icons.circle,
                  size: 14,
                  color: active ? Colors.white : color,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: steps.map((s) => chip(s.$1, s.$2)).toList(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: terminal
              .map((s) => chip(s.$1, s.$2, fill: activeIndex < 0))
              .toList(),
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, String? userId, String taskId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: const Text('Delete Task', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete this task?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              if (userId != null) {
                await NotificationService.instance
                    .cancel(NotificationService.taskNotificationId(taskId));
                await ref.read(taskRepositoryProvider).deleteTask(userId, taskId);
                ref.invalidate(taskListProvider);
                if (context.mounted) {
                  Navigator.pop(context); // pop dialog
                  context.pop(); // pop screen
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
