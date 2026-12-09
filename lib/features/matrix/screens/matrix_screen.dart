import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/matrix/providers/matrix_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';

class MatrixScreen extends ConsumerWidget {
  const MatrixScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Text(
                      'Priority Matrix',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.8,
                children: const [
                  _QuadrantCard(
                    quadrant: EisenhowerQuadrant.doFirst,
                    title: 'Do First',
                    subtitle: 'Urgent, Important',
                    icon: Icons.local_fire_department,
                    tintColor: AppColors.matrixRedTint,
                    borderColor: AppColors.matrixRedBorder,
                    iconColor: Colors.redAccent,
                  ),
                  _QuadrantCard(
                    quadrant: EisenhowerQuadrant.schedule,
                    title: 'Schedule',
                    subtitle: 'Not Urgent, important',
                    icon: Icons.calendar_month,
                    tintColor: AppColors.matrixBlueTint,
                    borderColor: AppColors.matrixBlueBorder,
                    iconColor: Colors.blueAccent,
                  ),
                  _QuadrantCard(
                    quadrant: EisenhowerQuadrant.delegate,
                    title: 'Delegate',
                    subtitle: 'Urgent, Not important',
                    icon: Icons.group,
                    tintColor: AppColors.matrixYellowTint,
                    borderColor: AppColors.matrixYellowBorder,
                    iconColor: Colors.orangeAccent,
                  ),
                  _QuadrantCard(
                    quadrant: EisenhowerQuadrant.eliminate,
                    title: 'Eliminate',
                    subtitle: 'Not Urgent, Not important',
                    icon: Icons.delete_outline,
                    tintColor: AppColors.matrixPurpleTint,
                    borderColor: AppColors.matrixPurpleBorder,
                    iconColor: Colors.purpleAccent,
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            const SliverToBoxAdapter(
              child: _UncategorizedTasksList(),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

class _QuadrantCard extends ConsumerWidget {
  final EisenhowerQuadrant quadrant;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tintColor;
  final Color borderColor;
  final Color iconColor;

  const _QuadrantCard({
    required this.quadrant,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tintColor,
    required this.borderColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(matrixTasksProvider(quadrant));

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _showExpandedQuadrant(context, ref, tasks);
      },
      child: Container(
        decoration: BoxDecoration(
          color: tintColor,
          border: Border.all(color: borderColor, width: 1.5),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: iconColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.darkTextSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tasks.length > 4 ? 4 : tasks.length,
                itemBuilder: (context, index) {
                  final task = tasks[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final userId = ref.read(currentUserIdProvider);
                            if (userId != null) {
                              ref.read(taskRepositoryProvider).completeTask(userId, task.id);
                              ref.invalidate(matrixTasksProvider);
                              ref.invalidate(taskListProvider);
                            }
                          },
                          child: Icon(
                            Icons.radio_button_unchecked,
                            color: AppColors.darkTextSecondary.withValues(alpha: 0.5),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.darkTextPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                _showQuickAddTask(context, ref);
              },
              child: const Row(
                children: [
                  Icon(Icons.add, color: AppColors.darkTextSecondary, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Task',
                    style: TextStyle(
                      color: AppColors.darkTextSecondary,
                      fontSize: 14,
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

  void _showExpandedQuadrant(BuildContext context, WidgetRef ref, List<Task> tasks) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              height: MediaQuery.of(context).size.height * 0.6,
              decoration: BoxDecoration(
                color: tintColor,
                border: Border.all(color: borderColor, width: 2),
                borderRadius: BorderRadius.circular(24),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: iconColor, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        title,
                        style: TextStyle(
                          color: iconColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.darkTextSecondary),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.darkTextSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: tasks.isEmpty
                        ? const Center(
                            child: Text(
                              'No tasks yet',
                              style: TextStyle(color: AppColors.darkTextSecondary),
                            ),
                          )
                        : ListView.builder(
                            itemCount: tasks.length,
                            itemBuilder: (context, index) {
                              final task = tasks[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16.0),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        final userId = ref.read(currentUserIdProvider);
                                        if (userId != null) {
                                          ref.read(taskRepositoryProvider).completeTask(userId, task.id);
                                          ref.invalidate(matrixTasksProvider);
                                          ref.invalidate(taskListProvider);
                                          Navigator.pop(context);
                                        }
                                      },
                                      child: Icon(
                                        Icons.radio_button_unchecked,
                                        color: AppColors.darkTextSecondary.withValues(alpha: 0.5),
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        task.title,
                                        style: const TextStyle(
                                          color: AppColors.darkTextPrimary,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    if (task.manualQuadrant != null)
                                      IconButton(
                                        tooltip: 'Return to automatic sorting',
                                        icon: const Icon(
                                          Icons.auto_awesome,
                                          color: AppColors.darkTextSecondary,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          HapticFeedback.mediumImpact();
                                          final userId = ref.read(currentUserIdProvider);
                                          if (userId != null) {
                                            final updated = task.copyWith(clearManualQuadrant: true);
                                            ref.read(taskRepositoryProvider).updateTask(userId, updated);
                                            ref.invalidate(matrixTasksProvider);
                                            ref.invalidate(uncategorizedMatrixTasksProvider);
                                            ref.invalidate(taskListProvider);
                                            Navigator.pop(context);
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showQuickAddTask(context, ref);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Task'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: borderColor.withValues(alpha: 0.2),
                      foregroundColor: iconColor,
                      elevation: 0,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  void _showQuickAddTask(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.darkSurfaceLight,
          title: Text(
            'Add to $title',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'What needs to be done?',
              hintStyle: TextStyle(color: AppColors.darkTextSecondary),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.darkTextSecondary),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primaryPurpleLight),
              ),
            ),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                _addTask(ref, value.trim());
                Navigator.pop(context);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppColors.darkTextSecondary)),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  _addTask(ref, controller.text.trim());
                  Navigator.pop(context);
                }
              },
              child: const Text('Add', style: TextStyle(color: AppColors.primaryPurpleLight)),
            ),
          ],
        );
      },
    );
  }

  void _addTask(WidgetRef ref, String title) {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    
    TaskPriority priority = TaskPriority.medium;
    if (quadrant == EisenhowerQuadrant.doFirst || quadrant == EisenhowerQuadrant.delegate) {
      priority = TaskPriority.high;
    }
    
    final newTask = Task(
      id: '',
      title: title,
      status: TaskStatus.todo,
      priority: priority,
      createdAt: DateTime.now(),
      manualQuadrant: quadrant,
    );
    
    ref.read(taskRepositoryProvider).createTask(userId, newTask);
    ref.invalidate(matrixTasksProvider);
    ref.invalidate(taskListProvider);
  }
}

class _UncategorizedTasksList extends ConsumerWidget {
  const _UncategorizedTasksList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(uncategorizedMatrixTasksProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider(color: AppColors.darkTextSecondary, height: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'ALL TASKS',
                style: TextStyle(
                  color: AppColors.darkTextSecondary.withValues(alpha: 0.6),
                  fontSize: 12,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Expanded(child: Divider(color: AppColors.darkTextSecondary, height: 1)),
          ],
        ),
        const SizedBox(height: 16),
        if (tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32.0),
            child: Text(
              'No tasks yet',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.darkTextSecondary),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.darkSurfaceLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            final userId = ref.read(currentUserIdProvider);
                            if (userId != null) {
                              ref.read(taskRepositoryProvider).completeTask(userId, task.id);
                              ref.invalidate(uncategorizedMatrixTasksProvider);
                              ref.invalidate(taskListProvider);
                            }
                          },
                          child: Icon(
                            Icons.radio_button_unchecked,
                            color: AppColors.darkTextSecondary.withValues(alpha: 0.5),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            task.title,
                            style: const TextStyle(
                              color: AppColors.darkTextPrimary,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const SizedBox(width: 32),
                        const Text('Move to', style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 14)),
                        const SizedBox(width: 12),
                        _MoveToButton(task: task, quadrant: EisenhowerQuadrant.doFirst, color: AppColors.matrixRedBorder, tint: AppColors.matrixRedTint),
                        const SizedBox(width: 8),
                        _MoveToButton(task: task, quadrant: EisenhowerQuadrant.schedule, color: AppColors.matrixBlueBorder, tint: AppColors.matrixBlueTint),
                        const SizedBox(width: 8),
                        _MoveToButton(task: task, quadrant: EisenhowerQuadrant.delegate, color: AppColors.matrixYellowBorder, tint: AppColors.matrixYellowTint),
                        const SizedBox(width: 8),
                        _MoveToButton(task: task, quadrant: EisenhowerQuadrant.eliminate, color: AppColors.matrixPurpleBorder, tint: AppColors.matrixPurpleTint),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _MoveToButton extends ConsumerWidget {
  final Task task;
  final EisenhowerQuadrant quadrant;
  final Color color;
  final Color tint;

  const _MoveToButton({
    required this.task,
    required this.quadrant,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        final userId = ref.read(currentUserIdProvider);
        if (userId != null) {
          final updated = task.copyWith(manualQuadrant: quadrant);
          ref.read(taskRepositoryProvider).updateTask(userId, updated);
          ref.invalidate(matrixTasksProvider);
          ref.invalidate(uncategorizedMatrixTasksProvider);
          ref.invalidate(taskListProvider);
        }
      },
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: tint,
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
