import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_repository.dart';

/// AI tool for reading the real status and progress of a project.
/// Answers questions like "How is the KLCC project going?"
class GetProjectStatusTool implements AssistantTool {
  final ProjectRepository _projectRepo;
  final TrackerRepository _trackerRepo;

  GetProjectStatusTool(
      {required ProjectRepository projectRepo,
      required TrackerRepository trackerRepo})
      : _projectRepo = projectRepo,
        _trackerRepo = trackerRepo;

  @override
  String get name => 'get_project_status';

  @override
  AssistantCapability get definition => AssistantCapability(
        name: 'get_project_status',
        description:
            'Get the current status, progress, flow stage, and tracker summary for a specific project. '
            'Use this when the user asks about how a project is going, its progress, or its current state.',
        category: ToolCategory.read,
        inputSchema: {
          'type': 'object',
          'properties': {
            'project_id': {
              'type': 'string',
              'description': 'The Firestore document ID of the project.',
            },
            'project_name': {
              'type': 'string',
              'description':
                  'The project name to search for (used if project_id is unknown).',
            },
          },
          'required': [],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final projectId = args['project_id'] as String?;
    final projectName = args['project_name'] as String?;

    Project? project;

    if (projectId != null && projectId.isNotEmpty) {
      project = await _projectRepo.getProject(userId, projectId);
    } else if (projectName != null && projectName.isNotEmpty) {
      final projects = await _projectRepo.getProjects(userId);
      project = projects
          .where((p) =>
              p.name.toLowerCase().contains(projectName.toLowerCase()))
          .firstOrNull;
    }

    if (project == null) {
      return const ToolError(
        errorCode: 'not_found',
        message: 'I could not find a project matching that name. '
          'Please check the project name or open the Projects tab to find it.',
      );
    }

    // Get trackers
    final trackers = await _trackerRepo.getTrackers(userId, project.id);

    final buffer = StringBuffer();
    buffer.writeln('**${project.name}**');
    if (project.client != null) {
      buffer.writeln('Client: ${project.client}');
    }
    buffer.writeln('Status: ${project.status.displayName}');
    if (project.currentFlowStage != null) {
      buffer.writeln('Current Flow Stage: ${project.currentFlowStage}');
    }
    buffer.writeln('Progress: ${project.progressValue.round()}%');

    if (trackers.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('Tracker Breakdown:');
      for (final tracker in trackers) {
        buffer.writeln(
            '- ${tracker.name}: ${tracker.completionPercent.round()}% complete');
      }
    } else {
      buffer.writeln();
      buffer.writeln('No trackers set up for this project yet.');
    }

    if (project.startDate != null || project.endDate != null) {
      buffer.writeln();
      if (project.startDate != null) {
        buffer.writeln(
            'Start: ${_formatDate(project.startDate!)}');
      }
      if (project.endDate != null) {
        buffer.writeln(
            'End: ${_formatDate(project.endDate!)}');
      }
    }

    return ToolSuccess(
      entityType: 'project',
      entityId: project.id,
      message: buffer.toString(),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';
}
