import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/ui/action_dispatcher.dart';
import 'package:mindspace/features/lists/providers/list_provider.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/core/theme/app_text_styles.dart';

class ListWidget extends ConsumerStatefulWidget {
  final String listId;

  const ListWidget({super.key, required this.listId});

  @override
  ConsumerState<ListWidget> createState() => _ListWidgetState();
}

class _ListWidgetState extends ConsumerState<ListWidget> {
  final _addItemController = TextEditingController();
  String? _editingItemId;
  final _editItemController = TextEditingController();

  @override
  void dispose() {
    _addItemController.dispose();
    _editItemController.dispose();
    super.dispose();
  }

  void _submitAddItem() {
    final text = _addItemController.text.trim();
    if (text.isNotEmpty) {
      ref.read(actionDispatcherProvider).dispatch(AddListItemAction(widget.listId, text));
      _addItemController.clear();
    }
  }
  
  void _submitEditItem(String itemId) {
    final text = _editItemController.text.trim();
    if (text.isNotEmpty) {
      ref.read(actionDispatcherProvider).dispatch(EditListItemAction(widget.listId, itemId, text));
    }
    setState(() => _editingItemId = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listAsync = ref.watch(listProvider(widget.listId));

    return listAsync.when(
      data: (list) {
        if (list == null) {
          return const SizedBox.shrink();
        }

        final items = list.items.toList()..sort((a, b) => a.order.compareTo(b.order));

        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      list.type == 'grocery' ? Icons.shopping_cart_outlined : 
                      list.type == 'packing' ? Icons.luggage_outlined : 
                      Icons.format_list_bulleted,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        list.title,
                        style: theme.textTheme.titleMedium!,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              
              // Items
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No items yet.', style: TextStyle(color: Colors.black54)),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isEditing = _editingItemId == item.id;
                    
                    return Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20.0),
                        color: Colors.red,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) {
                        ref.read(actionDispatcherProvider).dispatch(RemoveListItemAction(list.id, item.id));
                      },
                      child: isEditing 
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _editItemController,
                                    autofocus: true,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                    ),
                                    onSubmitted: (_) => _submitEditItem(item.id),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.check, color: theme.colorScheme.primary),
                                  onPressed: () => _submitEditItem(item.id),
                                )
                              ],
                            ),
                          )
                        : ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Checkbox(
                              value: item.isCompleted,
                              activeColor: theme.colorScheme.primary,
                              onChanged: (val) {
                                if (val != null) {
                                  ref.read(actionDispatcherProvider).dispatch(
                                    ToggleListItemAction(list.id, item.id, val)
                                  );
                                }
                              },
                            ),
                            title: Text(
                              item.text,
                              style: TextStyle(
                                decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                                color: item.isCompleted ? Colors.black38 : Colors.black87,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                _editingItemId = item.id;
                                _editItemController.text = item.text;
                              });
                            },
                          ),
                    );
                  },
                ),
                
              const Divider(height: 1),
              
              // Add Item Row
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.add, color: Colors.black38, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _addItemController,
                        decoration: const InputDecoration(
                          hintText: 'Add item...',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        onSubmitted: (_) => _submitAddItem(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Text('Error loading list: $err'),
    );
  }
}
