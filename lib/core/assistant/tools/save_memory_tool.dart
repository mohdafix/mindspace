import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'package:mindspace/features/mind/repositories/mind_repository.dart';

/// Tool: save_memory
///
/// Saves a piece of information, note, preference, or fact to the user's mind.
class SaveMemoryTool extends AssistantTool {
  final MindRepository _repo;

  SaveMemoryTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'save_memory',
    description: 'Saves important information, facts, notes, or user preferences '
        'to the system memory so it can be recalled later.',
    category: ToolCategory.write,
    inputSchema: {
      'type': 'object',
      'properties': {
        'title': {
          'type': 'string',
          'description': 'A concise title summarizing the memory.',
        },
        'content': {
          'type': 'string',
          'description': 'The detailed content, fact, or note being saved.',
        },
        'category': {
          'type': 'string',
          'enum': ['project', 'person', 'company', 'information', 'preference', 'note', 'document'],
          'description': 'The category of the memory. Default: note.',
        },
        'tags': {
          'type': 'array',
          'items': {'type': 'string'},
          'description': 'Tags to help categorize the memory.',
        },
        'importance': {
          'type': 'integer',
          'description': 'Importance from 1 to 5. Default is 3.',
        },
      },
      'required': ['title', 'content'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final categoryStr = args['category'] as String? ?? 'note';
      final category = MemoryCategoryExtension.fromFirestoreString(categoryStr);
      final tags = (args['tags'] as List<dynamic>?)?.cast<String>() ?? [];
      
      final memory = Memory(
        id: '',
        title: args['title'] as String,
        content: args['content'] as String,
        category: category,
        tags: tags,
        importance: args['importance'] as int? ?? 3,
        createdAt: DateTime.now(),
        aiGenerated: true,
      );

      final id = await _repo.createMemory(userId, memory.toFirestore());

      final dataToReturn = memory.toFirestore();
      dataToReturn['id'] = id;
      dataToReturn['created_at'] = memory.createdAt.toIso8601String();
      if (memory.updatedAt != null) {
        dataToReturn['updated_at'] = memory.updatedAt!.toIso8601String();
      }
      if (memory.lastUsedAt != null) {
        dataToReturn['last_used_at'] = memory.lastUsedAt!.toIso8601String();
      }

      return ToolSuccess(
        entityType: 'memory',
        entityId: id,
        message: 'Saved memory: "${memory.title}"',
        data: dataToReturn,
      );
    } catch (e) {
      return ToolError(
        errorCode: 'SAVE_FAILED',
        message: 'Failed to save memory: $e',
      );
    }
  }
}
