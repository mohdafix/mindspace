import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/widgets/task_card.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class TaskCollectionWidget extends ConsumerStatefulWidget {
  final TaskCollectionComponent component;

  const TaskCollectionWidget({super.key, required this.component});

  @override
  ConsumerState<TaskCollectionWidget> createState() => _TaskCollectionWidgetState();
}

class _TaskCollectionWidgetState extends ConsumerState<TaskCollectionWidget> {
  String? _manualLayout;

  @override
  Widget build(BuildContext context) {
    if (widget.component.taskIds.isEmpty) {
      return const Text('No items match your request.', style: TextStyle(color: Colors.black54));
    }

    final allTasks = ref.watch(taskListProvider).valueOrNull ?? [];
    final tasks = allTasks.where((t) => widget.component.taskIds.contains(t.id)).toList();

    if (tasks.isEmpty) {
      return const CircularProgressIndicator();
    }

    final activeLayout = _manualLayout ?? widget.component.layout;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLayoutSwitcher(activeLayout),
        const SizedBox(height: 12),
        if (activeLayout == 'kanban')
          _buildKanban(context, tasks)
        else if (activeLayout == 'table')
          _buildTable(context, tasks)
        else
          _buildList(context, tasks),
      ],
    );
  }

  Widget _buildLayoutSwitcher(String activeLayout) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'list', icon: Icon(Icons.view_list, size: 18), label: Text('List')),
            ButtonSegment(value: 'kanban', icon: Icon(Icons.view_kanban, size: 18), label: Text('Board')),
            ButtonSegment(value: 'table', icon: Icon(Icons.table_chart, size: 18), label: Text('Table')),
          ],
          selected: {activeLayout},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              _manualLayout = newSelection.first;
            });
          },
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            textStyle: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildList(BuildContext context, List<Task> tasks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: tasks.map((t) => Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: TaskCard(task: t, isActionable: true),
      )).toList(),
    );
  }

  Widget _buildTable(BuildContext context, List<Task> tasks) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          dataRowMinHeight: 48,
          dataRowMaxHeight: 48,
          columns: const [
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Task')),
            DataColumn(label: Text('Due')),
            DataColumn(label: Text('Priority')),
          ],
          rows: tasks.map((t) {
            return DataRow(
              cells: [
                DataCell(Text(t.status.name.toUpperCase(), style: const TextStyle(fontSize: 12))),
                DataCell(Text(t.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                DataCell(Text(t.dueDate != null ? '${t.dueDate!.month}/${t.dueDate!.day}' : '-')),
                DataCell(Text(t.priority.name)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildKanban(BuildContext context, List<Task> tasks) {
    // Group tasks
    final todo = tasks.where((t) => t.status == TaskStatus.todo || t.status == TaskStatus.inbox).toList();
    final inProgress = tasks.where((t) => t.status == TaskStatus.inProgress).toList();
    final done = tasks.where((t) => t.status == TaskStatus.completed).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KanbanColumn(title: 'TO DO', tasks: todo),
          _KanbanColumn(title: 'IN PROGRESS', tasks: inProgress),
          _KanbanColumn(title: 'DONE', tasks: done),
        ],
      ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final String title;
  final List<Task> tasks;

  const _KanbanColumn({required this.title, required this.tasks});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0, left: 4),
            child: Text(
              '$title (${tasks.length})',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ...tasks.map((t) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: TaskCard(task: t, isActionable: true),
          )),
        ],
      ),
    );
  }
}
