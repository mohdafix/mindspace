import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: create_task
///
/// Creates a new task via the existing [TaskRepository].
/// Resolves relative date strings ("today", "tomorrow") to actual dates.
class CreateTaskTool extends AssistantTool {
  final TaskRepository _repo;

  CreateTaskTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'create_task',
    description: 'Creates a new task for the user. Use when the user wants to '
        'add a reminder, to-do, follow-up, call, appointment, or any action item.',
    category: ToolCategory.write,
    inputSchema: {
      'type': 'object',
      'properties': {
        'title': {
          'type': 'string',
          'description': 'Clear, action-oriented task title.',
        },
        'description': {
          'type': 'string',
          'description': 'Optional additional details.',
        },
        'priority': {
          'type': 'string',
          'enum': ['low', 'medium', 'high', 'urgent'],
          'description': 'Task priority. Default: medium.',
        },
        'type': {
          'type': 'string',
          'enum': [
            'task', 'follow_up', 'call', 'message', 'purchase',
            'payment', 'appointment', 'personal', 'work'
          ],
          'description': 'Task type. Default: task.',
        },
        'due_date': {
          'type': 'string',
          'description': 'Due date as ISO8601 string.',
        },
        'client_name': {
          'type': 'string',
          'description': 'Client or person name, if relevant.',
        },
        'amount': {
          'type': 'number',
          'description': 'Amount in RM, if relevant.',
        },
        'project_id': {
          'type': 'string',
          'description': 'The exact ID of an existing project if this task belongs to one.',
        },
        'tags': {
          'type': 'array',
          'items': {'type': 'string'},
          'description': 'Any relevant tags (e.g. project name if project_id is unknown).',
        },
      },
      'required': ['title'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final title = args['title'] as String?;
    if (title == null || title.trim().isEmpty) {
      return const ToolError(
        errorCode: 'INVALID_ARGS',
        message: 'Task title is required.',
      );
    }

    try {
      final now = DateTime.now();
      final priority = _parsePriority(args['priority'] as String?);
      final type = _parseType(args['type'] as String?);
      final dueDate = _parseDate(args['due_date'] as String?, now);

      final task = Task(
        id: '',
        title: title.trim(),
        description: args['description'] as String?,
        status: TaskStatus.todo,
        priority: priority,
        type: type,
        dueDate: dueDate,
        clientName: args['client_name'] as String?,
        amount: args['amount'] != null
            ? (args['amount'] as num).toDouble()
            : null,
        projectId: args['project_id'] as String?,
        tags: args['tags'] != null 
            ? List<String>.from(args['tags'])
            : const [],
        createdAt: now,
        source: 'assistant',
        aiGenerated: true,
      );

      final taskId = await _repo.createTask(userId, task);

      return ToolSuccess(
        entityType: 'task',
        entityId: taskId,
        message: 'Task "$title" created successfully.',
        data: {
          'taskId': taskId,
          'title': title,
          'dueDate': dueDate?.toIso8601String(),
          'type': type.toFirestoreString(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'CREATE_FAILED',
        message: 'Failed to create task: $e',
      );
    }
  }

  TaskPriority _parsePriority(String? str) {
    if (str == null) return TaskPriority.medium;
    return TaskPriorityExtension.fromFirestoreString(str);
  }

  TaskType _parseType(String? str) {
    if (str == null) return TaskType.task;
    return TaskTypeExtension.fromFirestoreString(str);
  }

  /// Parses an ISO8601 date string.
  /// Relative dates like "today" or "tomorrow" should already be resolved
  /// by GPT-4o into ISO8601, but we handle them as a fallback.
  DateTime? _parseDate(String? str, DateTime now) {
    if (str == null || str.isEmpty) return null;

    final lower = str.toLowerCase().trim();
    if (lower == 'today') {
      return DateTime(now.year, now.month, now.day, 23, 59);
    }
    if (lower == 'tomorrow') {
      final tom = now.add(const Duration(days: 1));
      return DateTime(tom.year, tom.month, tom.day, 23, 59);
    }

    return DateTime.tryParse(str);
  }
}
