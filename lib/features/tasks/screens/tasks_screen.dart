import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/widgets/task_card.dart';
import 'package:mindspace/core/widgets/empty_state.dart' as empty;
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/tasks/widgets/task_filter_chips.dart';

class TasksScreen extends ConsumerStatefulWidget {
  final String? initialFilter;
  final bool autoFocusSearch;

  const TasksScreen({
    super.key,
    this.initialFilter,
    this.autoFocusSearch = false,
  });

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  late String _selectedFilter;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter ?? 'all';
    if (widget.autoFocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  final Set<String> _hiddenTaskIds = {};

  Future<bool> _completeTask(Task task) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return false;
    final repo = ref.read(taskRepositoryProvider);
    try {
      await repo.completeTask(userId, task.id);
      setState(() {
        _hiddenTaskIds.add(task.id);
      });
      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      if (mounted) {
        final isBill = task.type == TaskType.payment;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBill
                  ? (task.repeat != RepeatRule.none
                        ? 'Paid — next ${task.repeat.name} bill scheduled'
                        : 'Paid: ${task.title}')
                  : task.repeat != RepeatRule.none
                  ? 'Completed — next ${task.repeat.name} scheduled'
                  : 'Completed: ${task.title}',
            ),
          ),
        );
      }
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to complete: $e')));
      return false;
    }
  }

  Future<bool> _deferTask(Task task) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return false;
    final repo = ref.read(taskRepositoryProvider);
    try {
      await repo.deferTask(userId, task.id);
      setState(() {
        _hiddenTaskIds.add(task.id);
      });
      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Moved to tomorrow: ${task.title}')),
        );
      }
      return true;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to defer: $e')));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(taskListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tasks',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Manage your action items',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TaskFilterChips(
              selected: _selectedFilter,
              onSelected: (filter) {
                setState(() {
                  _selectedFilter = filter;
                });
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim().toLowerCase()),
                style: TextStyle(color: theme.colorScheme.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  hintStyle: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: theme.colorScheme.onSurfaceVariant,
                    size: 20,
                  ),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: theme.colorScheme.onSurfaceVariant,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: tasksAsync.when(
                data: (tasks) {
                  final filteredTasks = _filterTasks(
                    tasks,
                  ).where((task) => !_hiddenTaskIds.contains(task.id)).toList();

                  if (filteredTasks.isEmpty) {
                    return const empty.EmptyState(
                      icon: Icons.task_alt,
                      title: 'No tasks yet',
                      subtitle: 'Tap + to create your first task',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: filteredTasks.length,
                    itemBuilder: (context, index) {
                      final task = filteredTasks[index];
                      return Dismissible(
                            key: ValueKey(task.id),
                            direction: DismissDirection.horizontal,
                            onDismissed: (_) {},
                            confirmDismiss: (direction) async {
                              if (direction == DismissDirection.endToStart) {
                                return await _completeTask(task);
                              } else {
                                return await _deferTask(task);
                              }
                            },
                            background: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.centerLeft,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.post_add, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Tomorrow',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            secondaryBackground: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD32F2F),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              alignment: Alignment.centerRight,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Done',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 6.0,
                              ),
                              child: TaskCard(
                                task: task,
                                onTap: () => context.push('/tasks/${task.id}'),
                                onComplete: () => _completeTask(task),
                              ),
                            ),
                          )
                          .animate()
                          .fade(
                            duration: 400.ms,
                            delay: (index * 50).clamp(0, 500).ms,
                          )
                          .slideY(
                            begin: 0.1,
                            duration: 400.ms,
                            curve: Curves.easeOutQuad,
                          );
                    },
                  );
                },
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                ),
                error: (error, stack) => Center(
                  child: Text(
                    'Error: $error',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton(
          backgroundColor: theme.colorScheme.primary,
          onPressed: () => context.push('/tasks/create'),
          child: Icon(Icons.add, color: theme.colorScheme.onPrimary),
        ),
      ),
    );
  }

  List<Task> _filterTasks(List<Task> tasks) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final query = _searchQuery;
    return tasks.where((task) {
      if (query.isNotEmpty) {
        final haystack = [
          task.title,
          task.description ?? '',
          if (task.tags.isNotEmpty) task.tags.join(' '),
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      if (_selectedFilter == 'all') {
        return task.status != TaskStatus.completed;
      } else if (_selectedFilter == 'completed') {
        return task.status == TaskStatus.completed;
      } else if (_selectedFilter == 'today') {
        if (task.status == TaskStatus.completed) return false;
        final isDueToday = task.dueDate != null && DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day).isAtSameMomentAs(today);
        final isSchedToday = task.scheduledDate != null && DateTime(task.scheduledDate!.year, task.scheduledDate!.month, task.scheduledDate!.day).isAtSameMomentAs(today);
        return isDueToday || isSchedToday;
      } else if (_selectedFilter == 'upcoming') {
        if (task.status == TaskStatus.completed) return false;
        if (task.dueDate == null) return false;
        final due = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
        return due.isAfter(today);
      } else if (_selectedFilter == 'overdue') {
        if (task.status == TaskStatus.completed) return false;
        if (task.dueDate == null) return false;
        final due = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
        return due.isBefore(today);
      } else if (_selectedFilter == 'follow_ups') {
        return task.type == TaskType.followUp && task.status != TaskStatus.completed;
      } else if (_selectedFilter == 'waiting') {
        return task.status == TaskStatus.waiting;
      } else if (_selectedFilter == 'scheduled') {
        return task.scheduledDate != null && task.status != TaskStatus.completed;
      }
      return true;
    }).toList();
  }
}
