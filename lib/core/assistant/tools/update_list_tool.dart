import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/features/lists/providers/list_provider.dart';

class UpdateListTool extends AssistantTool {
  final Ref ref;

  UpdateListTool(this.ref);

  @override
  AssistantCapability get definition => const AssistantCapability(
        name: 'update_list',
        description: 'Adds, removes, or modifies items in an existing list.',
        category: ToolCategory.write,
        inputSchema: {
          'type': 'object',
          'properties': {
            'listId': {
              'type': 'string',
              'description': 'The ID of the list to update.'
            },
            'action': {
              'type': 'string',
              'enum': ['add_item', 'remove_item', 'edit_item', 'check_item', 'uncheck_item'],
              'description': 'The action to perform.'
            },
            'text': {
              'type': 'string',
              'description': 'The text to add or update. Required for add_item and edit_item.'
            },
            'itemId': {
              'type': 'string',
              'description': 'The ID of the specific item to modify. Required for remove, edit, check, uncheck.'
            },
            'itemTextMatch': {
              'type': 'string',
              'description': 'If itemId is unknown, provide the exact or partial text of the item to match.'
            }
          },
          'required': ['listId', 'action'],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final listId = args['listId'] as String;
    final action = args['action'] as String;
    final text = args['text'] as String?;
    String? itemId = args['itemId'] as String?;
    final itemTextMatch = args['itemTextMatch'] as String?;

    final repo = ref.read(listRepositoryProvider);
    final list = await repo.getList(userId, listId);
    
    if (list == null) {
      return ToolError(errorCode: 'NOT_FOUND', message: 'List $listId not found.');
    }

    // Try to resolve itemId from text match if missing
    if (itemId == null && itemTextMatch != null) {
      final match = list.items.where((i) => i.text.toLowerCase().contains(itemTextMatch.toLowerCase())).firstOrNull;
      if (match != null) {
        itemId = match.id;
      }
    }

    switch (action) {
      case 'add_item':
        if (text == null) return const ToolError(errorCode: 'MISSING_ARG', message: 'text is required to add item.');
        await repo.addListItem(userId, listId, text);
        return ToolSuccess(entityType: 'list', entityId: listId, message: 'Added "$text" to the list.');
      
      case 'remove_item':
        if (itemId == null) return const ToolError(errorCode: 'MISSING_ARG', message: 'Could not resolve itemId to remove.');
        await repo.removeListItem(userId, listId, itemId);
        return ToolSuccess(entityType: 'list', entityId: listId, message: 'Removed item from the list.');
        
      case 'edit_item':
        if (itemId == null || text == null) return const ToolError(errorCode: 'MISSING_ARG', message: 'itemId and text required.');
        await repo.editListItem(userId, listId, itemId, text);
        return ToolSuccess(entityType: 'list', entityId: listId, message: 'Updated item to "$text".');
        
      case 'check_item':
        if (itemId == null) return const ToolError(errorCode: 'MISSING_ARG', message: 'Could not resolve itemId.');
        await repo.toggleItem(userId, listId, itemId, true);
        return ToolSuccess(entityType: 'list', entityId: listId, message: 'Marked item as completed.');
        
      case 'uncheck_item':
        if (itemId == null) return const ToolError(errorCode: 'MISSING_ARG', message: 'Could not resolve itemId.');
        await repo.toggleItem(userId, listId, itemId, false);
        return ToolSuccess(entityType: 'list', entityId: listId, message: 'Marked item as incomplete.');
        
      default:
        return ToolError(errorCode: 'INVALID_ACTION', message: 'Unknown action $action');
    }
  }
}
