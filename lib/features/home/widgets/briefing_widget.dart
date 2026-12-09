import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:mindspace/core/assistant/assistant_provider.dart';
import 'package:mindspace/core/assistant/assistant_input.dart';

class BriefingWidget extends ConsumerWidget {
  const BriefingWidget({super.key});

  void _handleAction(String action, WidgetRef ref) {
    String text = '';
    if (action.contains('urgent')) {
      text = 'Show me my urgent tasks';
    } else if (action.contains('waiting')) {
      text = 'Show me what I am waiting on';
    } else if (action.contains('pipeline')) {
      text = 'Show me my work pipeline';
    } else if (action.contains('schedule')) {
      text = 'Show me my schedule';
    } else {
      text = action;
    }

    ref.read(assistantStateProvider.notifier).send(AssistantInput(text: text, attachments: []));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncBriefing = ref.watch(dailyBriefingProvider);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      alignment: Alignment.center,
      child: asyncBriefing.when(
        data: (text) => MarkdownBody(
          data: text,
          styleSheet: MarkdownStyleSheet(
            p: theme.textTheme.headlineSmall?.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w400,
              color: theme.colorScheme.onSurface,
            ),
            a: theme.textTheme.headlineSmall?.copyWith(
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
          ),
          onTapLink: (text, href, title) {
            if (href != null && href.startsWith('action:')) {
              _handleAction(href, ref);
            }
          },
        ),
        loading: () => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Mindspace is thinking...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        error: (err, stack) => Text(
          'Could not load briefing.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      ),
    );
  }
}