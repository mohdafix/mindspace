import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';

/// Tool: create_project
///
/// Creates a new project via the [ProjectRepository].
class CreateProjectTool extends AssistantTool {
  final ProjectRepository _repo;

  CreateProjectTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'create_project',
    description: 'Creates a new project for the user. Use when the user wants to group tasks together or start a new high-level initiative.',
    category: ToolCategory.write,
    inputSchema: {
      'type': 'object',
      'properties': {
        'name': {
          'type': 'string',
          'description': 'The name of the project.',
        },
        'description': {
          'type': 'string',
          'description': 'Optional description of the project.',
        },
        'color_value': {
          'type': 'number',
          'description': 'Optional hex color value as an integer. If omitted, a default color will be used.',
        },
      },
      'required': ['name'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final name = args['name'] as String?;
    if (name == null || name.trim().isEmpty) {
      return const ToolError(
        errorCode: 'INVALID_ARGS',
        message: 'Project name is required.',
      );
    }

    try {
      final description = args['description'] as String?;
      final colorValue = args['color_value'] != null ? (args['color_value'] as num).toInt() : 0xFF9D4EDD;

      final project = await _repo.createProject(
        userId,
        name.trim(),
        description: description,
        colorValue: colorValue,
      );

      return ToolSuccess(
        entityType: 'project',
        entityId: project.id,
        message: 'Project "$name" created successfully.',
        data: {
          'projectId': project.id,
          'name': project.name,
          'description': project.description,
          'status': project.status,
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'CREATE_FAILED',
        message: 'Failed to create project: $e',
      );
    }
  }
}
