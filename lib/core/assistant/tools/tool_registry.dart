import 'package:mindspace/core/assistant/ai_engine.dart' as ai;
import 'package:mindspace/core/assistant/tools/tool.dart';

/// Central registry of all tools available to the assistant.
///
/// Tools are registered at app startup and their definitions are
/// sent to GPT-4o so it knows what capabilities are available.
class ToolRegistry {
  final Map<String, AssistantTool> _tools = {};

  /// Register a tool. Throws if a tool with the same name is already registered.
  void register(AssistantTool tool) {
    final name = tool.definition.name;
    if (_tools.containsKey(name)) {
      throw StateError('Tool "$name" is already registered.');
    }
    _tools[name] = tool;
  }

  /// Look up a tool by name. Returns null if not found.
  AssistantTool? get(String name) => _tools[name];

  /// Whether the tool requires user confirmation before execution.
  bool requiresConfirmation(String name) {
    final tool = _tools[name];
    if (tool == null) return true; // unknown tools always require confirmation
    if (tool.definition.requiresConfirmationOverride != null) {
      return tool.definition.requiresConfirmationOverride!;
    }
    return tool.definition.category == ToolCategory.destructive;
  }

  /// All registered tool definitions, formatted for the AI engine.
  List<ai.ToolDefinition> get aiDefinitions => _tools.values.map((t) {
    final def = t.definition;
    return ai.ToolDefinition(
      name: def.name,
      description: def.description,
      parametersSchema: def.inputSchema,
    );
  }).toList();

  /// All registered tool names.
  List<String> get toolNames => _tools.keys.toList();
}
