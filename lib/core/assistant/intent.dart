/// Structured representation of what the user wants.
///
/// The assistant interprets natural language into an [AssistantIntent],
/// which is then resolved by the orchestrator via context and tools.
/// This enforces a strict separation between "what the user wants"
/// and "how the application performs it".
sealed class AssistantIntent {
  const AssistantIntent();
}

/// User wants to create a new task.
class CreateTaskIntent extends AssistantIntent {
  final String title;
  final String? description;
  final String? priority;
  final String? type;
  final String? dueDate;
  final String? personRef;
  final String? clientName;
  final double? amount;

  const CreateTaskIntent({
    required this.title,
    this.description,
    this.priority,
    this.type,
    this.dueDate,
    this.personRef,
    this.clientName,
    this.amount,
  });
}

/// User wants to search for something.
class SearchIntent extends AssistantIntent {
  final String query;
  final String? entityType;

  const SearchIntent({required this.query, this.entityType});
}

/// User is asking a question about their data.
class QueryIntent extends AssistantIntent {
  final String question;

  const QueryIntent({required this.question});
}

/// User is having a general conversation.
class ConversationalIntent extends AssistantIntent {
  final String message;

  const ConversationalIntent({required this.message});
}

/// User wants to update an existing entity.
class UpdateIntent extends AssistantIntent {
  final String entityType;
  final String entityId;
  final Map<String, dynamic> changes;

  const UpdateIntent({
    required this.entityType,
    required this.entityId,
    required this.changes,
  });
}

/// User wants to complete/finish a task.
class CompleteTaskIntent extends AssistantIntent {
  final String taskId;

  const CompleteTaskIntent({required this.taskId});
}

/// User wants to know what they're waiting on.
class WaitingOnIntent extends AssistantIntent {
  const WaitingOnIntent();
}

/// User wants to know about a specific project/entity.
class EntityLookupIntent extends AssistantIntent {
  final String entityType;
  final String reference;

  const EntityLookupIntent({
    required this.entityType,
    required this.reference,
  });
}

/// User wants to save something to memory.
class SaveMemoryIntent extends AssistantIntent {
  final String content;
  final String? category;

  const SaveMemoryIntent({required this.content, this.category});
}

/// User wants a daily overview / focus.
class DailyOverviewIntent extends AssistantIntent {
  const DailyOverviewIntent();
}

/// Could not determine what the user wants.
class UnknownIntent extends AssistantIntent {
  final String rawText;

  const UnknownIntent({required this.rawText});
}
