import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/home/widgets/assistant_input_section.dart';
import 'package:mindspace/core/assistant/assistant_provider.dart';
import 'package:mindspace/core/assistant/tools/tool.dart';
import 'package:mindspace/core/assistant/ui/workspace_renderer.dart';
import 'package:mindspace/features/home/widgets/briefing_widget.dart';

class AssistantScreen extends ConsumerWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    Future<void> onRefresh() async {
      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      // Invalidate the daily briefing as well so it refreshes on pull down
      ref.invalidate(dailyBriefingProvider);
      await ref.read(taskListProvider.future);
    }

    final assistantState = ref.watch(assistantStateProvider);
    final hasMessages = assistantState.messages.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant ✨'),
        centerTitle: true,
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: theme.colorScheme.primary,
          backgroundColor: theme.colorScheme.surface,
          onRefresh: onRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverPadding(padding: EdgeInsets.only(top: 24)),
              
              if (!hasMessages)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: const BriefingWidget(),
                  ),
                ),

              // === ASSISTANT INPUT BAR ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: _AssistantSection(),
                ),
              ),

              const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
            ],
          ),
        ),
      ),
    );
  }
}




class _AssistantSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assistantState = ref.watch(assistantStateProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // --- Chat Feed ---
        ...assistantState.messages.asMap().entries.map((entry) {
          final index = entry.key;
          final message = entry.value;
          
          if (message is AssistantUserMessage) {
            return _UserMessageBubble(message: message);
          } else if (message is AssistantBotMessage) {
            final isLatest = index == assistantState.messages.length - 1;
            return _BotMessageBubble(message: message, isLatest: isLatest);
          }
          return const SizedBox.shrink();
        }),

        // --- Processing indicator ---
        if (assistantState.isProcessing)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 24, left: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Thinking...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

        if (assistantState.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24, left: 16),
            child: Text(
              assistantState.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ),

        // --- Unified Multimodal Input ---
        const AssistantInputSection(),
      ],
    );
  }
}

class _UserMessageBubble extends StatelessWidget {
  final AssistantUserMessage message;

  const _UserMessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24, left: 48),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            message.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _BotMessageBubble extends StatelessWidget {
  final AssistantBotMessage message;
  final bool isLatest;

  const _BotMessageBubble({required this.message, this.isLatest = true});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final response = message.response;

    // Check if a task was created
    final createdTask = response.toolResults
        .whereType<ToolSuccess>()
        .where((r) => r.entityType == 'task' && r.entityId != null)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Assistant message text
          if (response.message.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(right: 12, top: 2),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: MarkdownBody(
                    data: response.message,
                    styleSheet: MarkdownStyleSheet(
                      p: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // Inline task confirmation card
          if (createdTask != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, left: 36),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            createdTask.data?['title'] as String? ?? 'Task created',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (createdTask.data?['dueDate'] != null)
                            Text(
                              'Due: ${_formatDate(createdTask.data!['dueDate'] as String)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      (createdTask.data?['type'] as String? ?? 'task').toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Dynamic Workspace Rendering (ONLY IF LATEST)
          if (response.workspace != null && isLatest)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: WorkspaceRenderer(workspace: response.workspace!),
            ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);

    if (d.isAtSameMomentAs(today)) return 'Today';
    if (d.isAtSameMomentAs(tomorrow)) return 'Tomorrow';

    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                     'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}';
  }
}