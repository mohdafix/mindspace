import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/workspace.dart';
import 'package:mindspace/core/assistant/ui/component_registry.dart';

/// Renders a complete [Workspace] domain model into Flutter UI.
class WorkspaceRenderer extends ConsumerWidget {
  final Workspace workspace;
  
  const WorkspaceRenderer({
    super.key,
    required this.workspace,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (workspace.state == WorkspaceState.dismissed) {
      return const SizedBox.shrink();
    }
    
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          if (workspace.title != null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getIconForType(workspace.workspaceType),
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      workspace.title!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
          // Sections
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: workspace.sections.map((section) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (section.title != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Text(
                            section.title!,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ...section.components.map((c) => ComponentRegistry.build(context, ref, c)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          
          // Actions (if any)
          if (workspace.actions.isNotEmpty)
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
               decoration: BoxDecoration(
                 border: Border(
                   top: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.1)),
                 ),
               ),
               child: Wrap(
                 spacing: 8,
                 runSpacing: 8,
                 children: workspace.actions.map((action) {
                   return ActionChip(
                     label: Text(action.label),
                     backgroundColor: theme.colorScheme.primaryContainer,
                     onPressed: () {
                       // Trigger action via orchestrator/intent
                     },
                   );
                 }).toList(),
               ),
             ),
        ],
      ),
    );
  }
  
  IconData _getIconForType(String type) {
    switch (type) {
      case 'daily_overview': return Icons.wb_sunny_rounded;
      case 'task_list': return Icons.checklist_rounded;
      case 'waiting_on': return Icons.hourglass_empty_rounded;
      case 'project': return Icons.folder_rounded;
      case 'planning': return Icons.map_rounded;
      case 'pipeline': return Icons.view_kanban_rounded;
      case 'schedule': return Icons.calendar_today_rounded;
      case 'area_takeoff': return Icons.architecture_rounded;
      default: return Icons.widgets_rounded;
    }
  }
}
