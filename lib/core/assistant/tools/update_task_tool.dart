import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: update_task
///
/// Updates an existing task, follow-up, or pipeline item.
class UpdateTaskTool extends AssistantTool {
  final TaskRepository _repo;

  UpdateTaskTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'update_task',
    description: 'Updates an existing task or pipeline item. Use this to move items to different pipeline stages, change due dates, or update status.',
    category: ToolCategory.write,
    inputSchema: {
      'type': 'object',
      'properties': {
        'task_id': {
          'type': 'string',
          'description': 'The ID of the task/item to update.',
        },
        'work_stage': {
          'type': 'string',
          'enum': ['claim', 'vo_quotation', 'pending_sign_off', 'approved'],
          'description': 'Optional pipeline stage to move this item to.',
        },
        'status': {
          'type': 'string',
          'enum': ['inbox', 'todo', 'in_progress', 'waiting', 'completed', 'cancelled'],
          'description': 'Optional status update.',
        },
        'due_date': {
          'type': 'string',
          'description': 'Optional new due date (ISO-8601).',
        },
        'title': {
          'type': 'string',
          'description': 'Optional new title.',
        },
        'description': {
          'type': 'string',
          'description': 'Optional new or appended description.',
        }
      },
      'required': ['task_id'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final taskId = args['task_id'] as String;
      
      final task = await _repo.getTask(userId, taskId);
      if (task == null) {
        return const ToolError(errorCode: 'NOT_FOUND', message: 'Task not found.');
      }

      var updated = task;
      final stageStr = args['work_stage'] as String?;
      if (stageStr != null) {
        updated = updated.copyWith(workStage: WorkStageExtension.fromFirestoreString(stageStr));
      }
      
      final statusStr = args['status'] as String?;
      if (statusStr != null) {
        updated = updated.copyWith(status: TaskStatusExtension.fromFirestoreString(statusStr));
      }

      final dueDateStr = args['due_date'] as String?;
      if (dueDateStr != null) {
        updated = updated.copyWith(dueDate: DateTime.tryParse(dueDateStr));
      }

      final title = args['title'] as String?;
      if (title != null) {
        updated = updated.copyWith(title: title);
      }

      final desc = args['description'] as String?;
      if (desc != null) {
        updated = updated.copyWith(description: desc);
      }

      await _repo.updateTask(userId, updated);

      return ToolSuccess(
        entityType: 'task',
        entityId: taskId,
        message: 'Task updated successfully.',
      );
    } catch (e) {
      return ToolError(
        errorCode: 'UPDATE_ERROR',
        message: 'Failed to update task: $e',
      );
    }
  }
}
