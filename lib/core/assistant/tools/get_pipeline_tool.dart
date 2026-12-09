import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: get_pipeline
///
/// Retrieves projects and work items from the pipeline.
class GetPipelineTool extends AssistantTool {
  final TaskRepository _repo;

  GetPipelineTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'get_pipeline',
    description: 'Retrieves active projects and work items from the pipeline. '
        'Use this when the user asks about quotes, approvals, claims, or active projects.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'stage': {
          'type': 'string',
          'enum': ['claim', 'vo_quotation', 'pending_sign_off', 'approved'],
          'description': 'Optional filter by pipeline stage.',
        },
        'client': {
          'type': 'string',
          'description': 'Optional filter by client name.',
        }
      },
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final stageStr = args['stage'] as String?;
      final clientStr = (args['client'] as String?)?.toLowerCase();

      final stage = stageStr != null ? WorkStageExtension.fromFirestoreString(stageStr) : null;
      
      // Get tasks. In a real app we might use a dedicated pipeline query.
      // Here we filter on the client side for simplicity.
      final tasks = await _repo.getTasks(userId, limit: 100);
      
      final matches = tasks.where((t) {
        if (t.type != TaskType.work && t.workStage == WorkStage.none) return false;
        if (stage != null && t.workStage != stage) return false;
        if (clientStr != null && t.clientName?.toLowerCase().contains(clientStr) != true) return false;
        // Don't show completed items by default unless specifically asked? 
        // For pipeline, usually we exclude completed.
        if (t.status == TaskStatus.completed) return false;
        return true;
      }).toList();

      return ToolSuccess(
        entityType: 'workspace_pipeline',
        message: 'Found \${matches.length} pipeline items.',
        data: {
          'items': matches.map((t) => {
            'id': t.id,
            'title': t.title,
            'stage': t.workStage.toFirestoreString(),
            'clientName': t.clientName,
            'amount': t.amount,
          }).toList(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'PIPELINE_ERROR',
        message: 'Failed to retrieve pipeline: $e',
      );
    }
  }
}
