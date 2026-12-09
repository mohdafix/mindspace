import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: get_waiting_on
///
/// Retrieves tasks and follow-ups that are blocked or waiting on someone else.
class GetWaitingOnTool extends AssistantTool {
  final TaskRepository _repo;

  GetWaitingOnTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'get_waiting_on',
    description: 'Retrieves items the user is waiting on, blocked by, or needs to follow up on.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {},
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final tasks = await _repo.getTasks(userId, limit: 100);
      
      final matches = tasks.where((t) {
        if (t.status == TaskStatus.completed) return false;
        
        final isWaitingStatus = t.status == TaskStatus.waiting;
        final hasWaitingFor = t.waitingFor != null && t.waitingFor!.isNotEmpty;
        final isFollowUpType = t.type == TaskType.followUp;
        
        return isWaitingStatus || hasWaitingFor || isFollowUpType;
      }).toList();

      return ToolSuccess(
        entityType: 'workspace_waiting_on',
        message: 'Found \${matches.length} items waiting on someone.',
        data: {
          'items': matches.map((t) => {
            'id': t.id,
            'title': t.title,
            'waitingFor': t.waitingFor,
            'dueDate': t.dueDate?.toIso8601String(),
          }).toList(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'WAITING_ON_ERROR',
        message: 'Failed to retrieve waiting items: $e',
      );
    }
  }
}
