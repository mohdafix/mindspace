import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class WorkPipelineScreen extends ConsumerStatefulWidget {
  const WorkPipelineScreen({super.key});

  @override
  ConsumerState<WorkPipelineScreen> createState() => _WorkPipelineScreenState();
}

class _WorkPipelineScreenState extends ConsumerState<WorkPipelineScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.85);
  int _currentPage = 0;

  final List<WorkStage> _stages = [
    WorkStage.claim,
    WorkStage.voQuotation,
    WorkStage.pendingSignOff,
    WorkStage.approved,
  ];

  String _getStageTitle(WorkStage stage) {
    switch (stage) {
      case WorkStage.claim: return 'Claims';
      case WorkStage.voQuotation: return 'VO Quotation';
      case WorkStage.pendingSignOff: return 'Pending Sign-off';
      case WorkStage.approved: return 'Approved';
      default: return 'Unknown';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tasksAsync = ref.watch(taskListProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Work Pipeline'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              context.push('/tasks/new?type=work&stage=${_stages[_currentPage].name}');
            },
          ),
        ],
      ),
      body: tasksAsync.when(
        data: (tasks) {
          final workTasks = tasks.where((t) => t.type == TaskType.work).toList();
          
          return Column(
            children: [
              // Column headers
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _stages.asMap().entries.map((entry) {
                    final index = entry.key;
                    final stage = entry.value;
                    final isSelected = _currentPage == index;
                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _getStageTitle(stage),
                          style: TextStyle(
                            color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemCount: _stages.length,
                  itemBuilder: (context, index) {
                    final stage = _stages[index];
                    final stageTasks = workTasks.where((t) => t.workStage == stage).toList();
                    
                    return _PipelineColumn(
                      title: _getStageTitle(stage),
                      tasks: stageTasks,
                      stage: stage,
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _PipelineColumn extends ConsumerWidget {
  final String title;
  final List<Task> tasks;
  final WorkStage stage;

  const _PipelineColumn({
    required this.title,
    required this.tasks,
    required this.stage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userId = ref.watch(currentUserIdProvider);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: DragTarget<Task>(
              onWillAcceptWithDetails: (details) {
                return details.data.workStage != stage;
              },
              onAcceptWithDetails: (details) async {
                if (userId == null) return;
                final task = details.data;
                final updated = task.copyWith(workStage: stage);
                await ref.read(taskRepositoryProvider).updateTask(userId, updated);
                ref.invalidate(taskListProvider);
              },
              builder: (context, candidateData, rejectedData) {
                return Container(
                  decoration: BoxDecoration(
                    color: candidateData.isNotEmpty ? theme.colorScheme.primary.withValues(alpha: 0.05) : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  child: tasks.isEmpty
                      ? Center(
                          child: Text(
                            'Drop here',
                            style: TextStyle(color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          itemCount: tasks.length,
                          itemBuilder: (context, index) {
                            final task = tasks[index];
                            return LongPressDraggable<Task>(
                              data: task,
                              feedback: Material(
                                elevation: 8,
                                color: Colors.transparent,
                                child: SizedBox(
                                  width: MediaQuery.of(context).size.width * 0.8,
                                  child: WorkPipelineCard(task: task),
                                ),
                              ),
                              childWhenDragging: Opacity(
                                opacity: 0.3,
                                child: WorkPipelineCard(task: task),
                              ),
                              child: WorkPipelineCard(task: task),
                            );
                          },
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

class WorkPipelineCard extends StatelessWidget {
  final Task task;

  const WorkPipelineCard({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyFormatter = NumberFormat.currency(locale: 'ms_MY', symbol: 'RM ', decimalDigits: 2);
    
    final isOverdue = task.dueDate != null && task.dueDate!.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: () => context.push('/tasks/${task.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (task.amount != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        currencyFormatter.format(task.amount),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (task.clientName != null && task.clientName!.isNotEmpty) ...[
                Row(
                  children: [
                    Icon(Icons.business, size: 14, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      task.clientName!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
              if (task.dueDate != null)
                Row(
                  children: [
                    Icon(
                      Icons.event, 
                      size: 14, 
                      color: isOverdue ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Due ${AppDateUtils.formatRelative(task.dueDate!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isOverdue ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
                        fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
