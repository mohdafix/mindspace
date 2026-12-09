/// Category of a tool, used to enforce confirmation policies.
enum ToolCategory {
  /// Read-only queries. No confirmation needed.
  read,

  /// Creates or modifies data. Usually no confirmation needed.
  write,

  /// Deletes data or performs irreversible actions. Confirmation required.
  destructive,
}

/// The result of executing a tool.
sealed class ToolResult {
  const ToolResult();

  Map<String, dynamic> toJson();
}

class ToolSuccess extends ToolResult {
  final String entityType;
  final String? entityId;
  final String message;
  final Map<String, dynamic>? data;

  const ToolSuccess({
    required this.entityType,
    this.entityId,
    required this.message,
    this.data,
  });

  @override
  Map<String, dynamic> toJson() => {
    'success': true,
    'entityType': entityType,
    if (entityId != null) 'entityId': entityId,
    'message': message,
    if (data != null) ...data!,
  };
}

class ToolError extends ToolResult {
  final String errorCode;
  final String message;

  const ToolError({required this.errorCode, required this.message});

  @override
  Map<String, dynamic> toJson() => {
    'success': false,
    'errorCode': errorCode,
    'message': message,
  };
}

/// Base class for all assistant tools.
///
/// Each tool exposes a [definition] used by the LLM to decide when to
/// invoke it, and an [execute] method that performs the actual work
/// through existing domain repositories.
abstract class AssistantTool {
  /// The capability's metadata, used to generate the OpenAI function schema.
  AssistantCapability get definition;

  /// Execute the tool with the given [args].
  /// [userId] is the authenticated user performing the action.
  Future<ToolResult> execute(String userId, Map<String, dynamic> args);
}

/// Metadata describing a capability of the assistant.
/// This provides rich semantic information to the orchestrator and LLM.
class AssistantCapability {
  final String id;
  final String name;
  final String description;
  final ToolCategory category;
  final Map<String, dynamic> inputSchema;
  final Map<String, dynamic>? outputSchema;
  final List<String> examples;
  final bool? requiresConfirmationOverride;

  const AssistantCapability({
    required this.name,
    required this.description,
    required this.category,
    required this.inputSchema,
    this.outputSchema,
    this.examples = const [],
    this.requiresConfirmationOverride,
  }) : id = name;
}
