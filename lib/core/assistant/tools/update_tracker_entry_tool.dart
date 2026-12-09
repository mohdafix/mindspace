import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/pending_change_model.dart';
import 'package:mindspace/features/projects/repositories/ai_session_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_entry_repository.dart';

/// AI tool for proposing tracker entry updates via Pending Changes.
/// NEVER directly modifies tracker data — always creates a PendingChange.
class UpdateTrackerEntryTool implements AssistantTool {
  final AiSessionRepository _sessionRepo;
  final TrackerEntryRepository _entryRepo;

  UpdateTrackerEntryTool({
    required AiSessionRepository sessionRepo,
    required TrackerEntryRepository entryRepo,
  })  : _sessionRepo = sessionRepo,
        _entryRepo = entryRepo;

  @override
  String get name => 'update_tracker_entry';

  @override
  AssistantCapability get definition => AssistantCapability(
        name: 'update_tracker_entry',
        description:
            'Propose an update to a tracker entry in a project. '
            'This does NOT apply the change immediately — it creates a pending suggestion '
            'that the user must review and accept or reject in the Project detail view. '
            'Use this when the user describes a status update to a project item.',
        category: ToolCategory.write,
        inputSchema: {
          'type': 'object',
          'properties': {
            'project_id': {
              'type': 'string',
              'description': 'The Firestore document ID of the project.',
            },
            'tracker_id': {
              'type': 'string',
              'description': 'The Firestore document ID of the tracker.',
            },
            'entry_id': {
              'type': 'string',
              'description': 'The Firestore document ID of the tracker entry.',
            },
            'field': {
              'type': 'string',
              'description':
                  'The field to update: "status", "is_done", or "progress_percent".',
            },
            'new_value': {
              'description':
                  'The new value for the field (string, boolean, or number).',
            },
            'reasoning': {
              'type': 'string',
              'description': 'Why this change is being proposed.',
            },
          },
          'required': ['project_id', 'tracker_id', 'entry_id', 'field', 'new_value', 'reasoning'],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final projectId = args['project_id'] as String?;
    final trackerId = args['tracker_id'] as String?;
    final entryId = args['entry_id'] as String?;
    final field = args['field'] as String?;
    final newValue = args['new_value'];
    final reasoning = args['reasoning'] as String? ?? '';

    if (projectId == null ||
        trackerId == null ||
        entryId == null ||
        field == null) {
      return const ToolError(
        errorCode: 'missing_arguments',
        message: 'I need the project_id, tracker_id, entry_id, and field to propose an update.'
      );
    }

    // Read the current entry for previousValues
    final entries = await _entryRepo.getEntries(userId, projectId, trackerId);
    final entry = entries.where((e) => e.id == entryId).firstOrNull;
    final previousValues = <String, dynamic>{};
    if (entry != null) {
      previousValues['status'] = entry.status;
      previousValues['is_done'] = entry.isDone;
      previousValues['progress_percent'] = entry.progressPercent;
    }

    final change = PendingChange(
      id: '',
      status: 'pending',
      source: 'conversation',
      description: 'Update $field to "$newValue"',
      targetType: 'tracker_entry',
      trackerId: trackerId,
      entryId: entryId,
      proposedChanges: {field: newValue},
      previousValues: previousValues,
      confidence: 'user_told_me',
      aiReasoning: reasoning,
      createdAt: DateTime.now(),
    );

    // Using the standalone pending change method
    await _sessionRepo.addStandalonePendingChange(userId, projectId, change);

    return const ToolSuccess(
      entityType: 'pending_change',
      message: "I've noted the update and added it as a pending suggestion for this project. Open the project to review and accept or reject the change."
    );
  }
}
