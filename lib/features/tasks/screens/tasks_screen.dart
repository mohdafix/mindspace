import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/tasks/widgets/task_filter_chips.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String _selectedFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to complete: $e')),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to defer: $e')),
      );
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(taskListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tasks',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Manage your action items',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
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
                onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                  filled: true,
                  fillColor: const Color(0xFF12121A),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
                  final filteredTasks = _filterTasks(tasks)
                      .where((task) => !_hiddenTaskIds.contains(task.id))
                      .toList();
                  
                  if (filteredTasks.isEmpty) {
                    return const _EmptyState();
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
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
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
                              Text('Tomorrow', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        secondaryBackground: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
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
                              Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        child: _TaskCard(task: task),
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF9D4EDD),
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
          backgroundColor: const Color(0xFF9D4EDD),
          onPressed: () => context.push('/tasks/create'),
          child: const Icon(Icons.add, color: Colors.white),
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
      } else if (_selectedFilter == 'today') {
        if (task.dueDate == null) return false;
        final due = task.dueDate!;
        return DateTime(due.year, due.month, due.day).isAtSameMomentAs(today);
      } else if (_selectedFilter == 'upcoming') {
        if (task.dueDate == null) return false;
        final due = task.dueDate!;
        return DateTime(due.year, due.month, due.day).isAfter(today);
      } else if (_selectedFilter == 'inbox') {
        return task.status == TaskStatus.inbox;
      } else if (_selectedFilter == 'completed') {
        return task.status == TaskStatus.completed;
      } else if (_selectedFilter == 'bills') {
        return task.type == TaskType.payment && task.status != TaskStatus.completed;
      }
      return true;
    }).toList();
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.task_alt,
            size: 64,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          const Text(
            'No tasks yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap + to create your first task',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final Task task;
  
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          task.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.tags.isNotEmpty || task.deferredCount > 0 ||
                task.quoteStatus != QuoteStatus.none ||
                task.repeat != RepeatRule.none)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (task.repeat != RepeatRule.none)
                      _chip(
                        icon: Icons.repeat,
                        color: const Color(0xFF9D4EDD),
                        text: task.repeat.name,
                      ),
                    if (task.tags.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.folder_outlined, size: 14, color: Color(0xFF9D4EDD)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              task.tags.first,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9D4EDD),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (task.deferredCount > 0)
                      _chip(
                        icon: Icons.snooze,
                        color: Colors.orangeAccent,
                        text: 'deferred ×${task.deferredCount}',
                      ),
                    if (task.quoteStatus != QuoteStatus.none &&
                        task.clientName != null &&
                        task.clientName!.isNotEmpty)
                      _chip(
                        icon: _quoteIcon(task.quoteStatus),
                        color: _quoteColor(task.quoteStatus),
                        text: task.clientName!,
                      ),
                  ],
                ),
              ),
            if (task.description != null && task.description!.isNotEmpty)
              Text(
                task.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70),
              ),
          ],
        ),
        onTap: () => context.push('/tasks/${task.id}'),
        ),
      ),
    );
  }

  Widget _chip({required IconData icon, required Color color, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  IconData _quoteIcon(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.draft: return Icons.edit_note;
      case QuoteStatus.sent: return Icons.send_outlined;
      case QuoteStatus.followUp: return Icons.schedule;
      case QuoteStatus.won: return Icons.check_circle_outline;
      case QuoteStatus.lost: return Icons.cancel_outlined;
      case QuoteStatus.none: return Icons.request_quote;
    }
  }

  Color _quoteColor(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.won: return Colors.green;
      case QuoteStatus.lost: return Colors.redAccent;
      case QuoteStatus.sent: return const Color(0xFF9D4EDD);
      case QuoteStatus.followUp: return Colors.orangeAccent;
      case QuoteStatus.draft: return Colors.lightBlueAccent;
      case QuoteStatus.none: return Colors.white54;
    }
  }
}
