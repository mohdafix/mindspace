import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

/// Tool: get_schedule
///
/// Retrieves calendar events and scheduled tasks for a specific date or range.
class GetScheduleTool extends AssistantTool {
  final TaskRepository _repo;

  GetScheduleTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'get_schedule',
    description: 'Retrieves calendar events and scheduled tasks. Use this when the user asks about their schedule, meetings, or what their day/afternoon looks like.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'date': {
          'type': 'string',
          'description': 'The target date in YYYY-MM-DD format. Default is today.',
        }
      },
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final dateStr = args['date'] as String?;
      DateTime targetDate = DateTime.now();
      if (dateStr != null) {
        targetDate = DateTime.parse(dateStr);
      }
      
      final startOfDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final tasks = await _repo.getTasks(userId, limit: 200);
      
      final matches = tasks.where((t) {
        if (t.status == TaskStatus.completed) return false;
        if (t.dueDate == null) return false;
        
        final due = t.dueDate!;
        return due.isAfter(startOfDay.subtract(const Duration(seconds: 1))) && 
               due.isBefore(endOfDay);
      }).toList();
      
      // Sort chronologically
      matches.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

      return ToolSuccess(
        entityType: 'workspace_schedule',
        message: 'Found \${matches.length} scheduled items.',
        data: {
          'items': matches.map((t) => {
            'id': t.id,
            'title': t.title,
            'type': t.type.toFirestoreString(),
            'dueDate': t.dueDate!.toIso8601String(),
          }).toList(),
          'date': targetDate.toIso8601String(),
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'SCHEDULE_ERROR',
        message: 'Failed to retrieve schedule: $e',
      );
    }
  }
}
