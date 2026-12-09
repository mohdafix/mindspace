import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/core/widgets/section_header.dart';
import 'package:mindspace/features/planner/providers/planner_provider.dart';

/// Home-screen card for the AI daily planner.
/// Offers a "Plan my day" action with mode + context toggles, and surfaces
/// today's existing plan if one was already generated.
class DailyPlannerCard extends ConsumerWidget {
  const DailyPlannerCard({super.key});

  Future<void> _generate(BuildContext context, WidgetRef ref, {required bool review}) async {
    final notifier = ref.read(planProvider.notifier);
    final plan = review
        ? await notifier.generateReview()
        : await notifier.generatePlan();
    if (!context.mounted) return;
    if (plan != null) {
      context.push('/plan/review');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not generate. Check your AI settings.')),
      );
    }
  }

  static bool get _isEvening {
    final hour = DateTime.now().hour;
    return hour >= 17 || hour < 5;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final planState = ref.watch(planProvider);
    final notifier = ref.read(planProvider.notifier);
    final isEvening = _isEvening;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.auto_awesome, color: theme.colorScheme.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isEvening ? 'AI Day Review' : 'AI Daily Planner',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isEvening
                ? 'Summarise today and see what to focus on tomorrow.'
                : 'Let AI organise your day by priority, type, and time.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (!isEvening) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                _ModeChip(
                  label: 'Priority List',
                  icon: Icons.list_alt,
                  selected: notifier.mode == PlanMode.ordered,
                  onTap: () => notifier.setMode(PlanMode.ordered),
                ),
                const SizedBox(width: 8),
                _ModeChip(
                  label: 'Time Block',
                  icon: Icons.schedule,
                  selected: notifier.mode == PlanMode.timeBlocked,
                  onTap: () => notifier.setMode(PlanMode.timeBlocked),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: notifier.includeMemories,
                onChanged: (v) => notifier.setIncludeMemories(v),
                activeTrackColor: theme.colorScheme.primary,
                title: Text(
                  'Include memories for context',
                  style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 14),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: planState.isLoading
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
                    ),
                  )
                : ElevatedButton(
                    onPressed: () => _generate(context, ref, review: isEvening),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      isEvening ? 'Review today' : 'Plan my day',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary.withValues(alpha: 0.18) : theme.colorScheme.onSurface.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section wrapper around the card, used directly in the home screen.
class DailyPlannerSection extends StatelessWidget {
  final String title;
  final Widget child;

  const DailyPlannerSection({
    super.key,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        child,
      ],
    );
  }
}
