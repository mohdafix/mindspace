import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: search_tasks
///
/// Searches the user's tasks by text query.
class SearchTasksTool extends AssistantTool {
  final TaskRepository _repo;

  SearchTasksTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'search_tasks',
    description: 'Searches the user\'s tasks. Returns matching tasks with '
        'their IDs, titles, statuses, and due dates.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'query': {
          'type': 'string',
          'description': 'Search text to match against task titles and descriptions.',
        },
        'status': {
          'type': 'string',
          'enum': ['inbox', 'todo', 'in_progress', 'waiting', 'completed', 'cancelled'],
          'description': 'Optional filter by task status.',
        },
        'layout': {
          'type': 'string',
          'enum': ['list', 'kanban', 'table'],
          'description': 'How the user wants to see the tasks. Default: list. Use kanban if they want a board, table if they want a grid.',
        },
        'limit': {
          'type': 'integer',
          'description': 'Maximum number of results. Default: 10.',
        },
      },
      'required': ['query'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final query = (args['query'] as String? ?? '').toLowerCase();
      final statusStr = args['status'] as String?;
      final limit = args['limit'] as int? ?? 10;

      final status = statusStr != null
          ? TaskStatusExtension.fromFirestoreString(statusStr)
          : null;

      final tasks = await _repo.getTasks(userId, status: status, limit: 50);

      // Client-side text filter (Firestore doesn't support full-text search)
      final matches = tasks.where((t) {
        final haystack = '${t.title} ${t.description ?? ''} '
            '${t.clientName ?? ''} ${t.tags.join(' ')}'.toLowerCase();
        return haystack.contains(query);
      }).take(limit).toList();

      final layout = args['layout'] as String? ?? 'list';

      return ToolSuccess(
        entityType: 'task_list',
        message: 'Found ${matches.length} task(s).',
        data: {
          'count': matches.length,
          'layout': layout,
          'tasks': matches.map((t) => {
            'id': t.id,
            'title': t.title,
            'status': t.status.toFirestoreString(),
            'priority': t.priority.toFirestoreString(),
            'type': t.type.toFirestoreString(),
            'dueDate': t.dueDate?.toIso8601String(),
            'clientName': t.clientName,
          }).toList(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'SEARCH_FAILED',
        message: 'Failed to search tasks: $e',
      );
    }
  }
}

/// Tool: get_today
///
/// Returns the user's tasks due today.
class GetTodayTool extends AssistantTool {
  final TaskRepository _repo;

  GetTodayTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'get_today',
    description: 'Returns all tasks due today, including overdue tasks. '
        'Use when the user asks what they need to do today or what\'s on their plate.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'layout': {
          'type': 'string',
          'enum': ['list', 'kanban', 'table'],
          'description': 'How the user wants to see the tasks. Default: list.',
        },
      },
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final tasks = await _repo.getTasksDueToday(userId);
      final layout = args['layout'] as String? ?? 'list';

      final active = tasks.where((t) =>
          t.status != TaskStatus.completed &&
          t.status != TaskStatus.cancelled).toList();

      return ToolSuccess(
        entityType: 'task_list',
        message: '${active.length} task(s) due today.',
        data: {
          'count': active.length,
          'layout': layout,
          'tasks': active.map((t) => {
            'id': t.id,
            'title': t.title,
            'status': t.status.toFirestoreString(),
            'priority': t.priority.toFirestoreString(),
            'type': t.type.toFirestoreString(),
            'dueDate': t.dueDate?.toIso8601String(),
            'clientName': t.clientName,
          }).toList(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'FETCH_FAILED',
        message: 'Failed to fetch today\'s tasks: $e',
      );
    }
  }
}
