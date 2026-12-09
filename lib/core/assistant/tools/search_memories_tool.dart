import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'package:mindspace/features/mind/repositories/mind_repository.dart';

/// Tool: search_memories
///
/// Searches the user's memories, facts, preferences, and notes.
class SearchMemoriesTool extends AssistantTool {
  final MindRepository _repo;

  SearchMemoriesTool(this._repo);

  @override
  AssistantCapability get definition => const AssistantCapability(
    name: 'search_memories',
    description: 'Searches the user\'s saved memories, facts, preferences, and notes. '
        'Use this when answering questions about the user or retrieving saved information.',
    category: ToolCategory.read,
    inputSchema: {
      'type': 'object',
      'properties': {
        'query': {
          'type': 'string',
          'description': 'Search text to match against memory titles and content.',
        },
        'limit': {
          'type': 'integer',
          'description': 'Maximum number of results. Default: 10.',
        },
      },
      'required': ['query'],
    },
  );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    try {
      final query = (args['query'] as String? ?? '').toLowerCase();
      final limit = args['limit'] as int? ?? 10;

      final memories = await _repo.getMemories(userId, limit: 100);

      // Client-side text filter (Firestore doesn't support full-text search)
      final matches = memories.where((m) {
        final title = (m['title'] as String? ?? '').toLowerCase();
        final content = (m['content'] as String? ?? '').toLowerCase();
        final tags = (m['tags'] as List<dynamic>? ?? []).join(' ').toLowerCase();
        
        final haystack = '$title $content $tags';
        return haystack.contains(query);
      }).take(limit).toList();

      // Convert Timestamps to Strings to avoid JSON encoding errors
      final safeMatches = matches.map((m) {
        final safeMap = Map<String, dynamic>.from(m);
        if (safeMap['created_at'] != null) {
          safeMap['created_at'] = (safeMap['created_at'] as dynamic).toDate().toIso8601String();
        }
        if (safeMap['updated_at'] != null) {
          safeMap['updated_at'] = (safeMap['updated_at'] as dynamic).toDate().toIso8601String();
        }
        if (safeMap['last_used_at'] != null) {
          safeMap['last_used_at'] = (safeMap['last_used_at'] as dynamic).toDate().toIso8601String();
        }
        return safeMap;
      }).toList();

      return ToolSuccess(
        entityType: 'memory_list',
        message: 'Found ${safeMatches.length} memory(s).',
        data: {
          'count': safeMatches.length,
          'memories': safeMatches,
        },
      );
    } catch (e) {
      return ToolError(
        errorCode: 'SEARCH_FAILED',
        message: 'Failed to search memories: $e',
      );
    }
  }
}
