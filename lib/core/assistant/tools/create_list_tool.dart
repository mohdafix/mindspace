import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/features/lists/providers/list_provider.dart';

class CreateListTool extends AssistantTool {
  final Ref ref;

  CreateListTool(this.ref);

  @override
  AssistantCapability get definition => const AssistantCapability(
        name: 'create_list',
        description: 'Creates a new generic list or checklist (e.g. grocery, packing, action items).',
        category: ToolCategory.write,
        inputSchema: {
          'type': 'object',
          'properties': {
            'title': {
              'type': 'string',
              'description': 'The title of the list, e.g. "Grocery List" or "Packing List".'
            },
            'type': {
              'type': 'string',
              'description': 'Optional classification of the list (e.g. "grocery", "packing", "inspection").'
            },
            'items': {
              'type': 'array',
              'items': {'type': 'string'},
              'description': 'Initial items to add to the list.'
            }
          },
          'required': ['title'],
        },
      );

  @override
  Future<ToolResult> execute(String userId, Map<String, dynamic> args) async {
    final title = args['title'] as String;
    final type = args['type'] as String?;
    final itemsList = args['items'] as List<dynamic>?;
    final items = itemsList?.map((e) => e.toString()).toList() ?? [];

    final repo = ref.read(listRepositoryProvider);
    final newList = await repo.createList(userId, title, type: type, items: items);

    return ToolSuccess(
      entityType: 'list',
      entityId: newList.id,
      message: 'Created list "$title" with ${items.length} items.',
      data: {'title': title, 'listId': newList.id},
    );
  }
}
