import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(taskListProvider).valueOrNull ?? [];
    final stats = ref.watch(taskStatsProvider);
    final totalActive = stats.doFirstCount + stats.scheduleCount + stats.delegateCount + stats.eliminateCount;

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  const Icon(Icons.auto_graph, color: AppColors.primaryPurpleLight, size: 28),
                  const SizedBox(width: 12),
                  const Text(
                    'Insights',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              // Weekly Productivity Bar Chart
              const Text(
                'Weekly Productivity',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                height: 200,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.darkSurfaceLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _buildDynamicChart(tasks),
              ),
              const SizedBox(height: 32),

              // Quadrant Breakdown
              const Text(
                'Quadrant Load',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.darkSurfaceLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    _buildProgressRow('Do First', stats.doFirstCount, totalActive, AppColors.matrixRedTint, AppColors.matrixRedBorder),
                    const SizedBox(height: 16),
                    _buildProgressRow('Schedule', stats.scheduleCount, totalActive, AppColors.matrixBlueTint, AppColors.matrixBlueBorder),
                    const SizedBox(height: 16),
                    _buildProgressRow('Delegate', stats.delegateCount, totalActive, AppColors.matrixYellowTint, AppColors.matrixYellowBorder),
                    const SizedBox(height: 16),
                    _buildProgressRow('Eliminate', stats.eliminateCount, totalActive, AppColors.matrixPurpleTint, AppColors.matrixPurpleBorder),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              
              // AI Coaching
              const Text(
                'AI Coaching',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primaryPurple.withValues(alpha: 0.3), AppColors.darkSurfaceLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _QuadrantStat(label: 'DO FIRST', count: stats.doFirstCount, color: AppColors.error),
                        const SizedBox(height: 6),
                        _QuadrantStat(label: 'SCHEDULE', count: stats.scheduleCount, color: AppColors.primaryPurple),
                        const SizedBox(height: 6),
                        _QuadrantStat(label: 'DELEGATE', count: stats.delegateCount, color: AppColors.warning),
                        const SizedBox(height: 6),
                        _QuadrantStat(label: 'ELIMINATE', count: stats.eliminateCount, color: AppColors.darkTextSecondary),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Optimize Your Flow',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            stats.eliminateCount > 2 
                                ? "You have ${stats.eliminateCount} tasks in Eliminate. Consider dropping them to clear your mental space."
                                : stats.delegateCount == 0 && totalActive > 5
                                    ? "You have a lot on your plate but nothing delegated. Can you offload any tasks to others?"
                                    : "You're balancing your tasks well! Keep prioritizing your 'Do First' quadrant.",
                            style: const TextStyle(color: AppColors.darkTextSecondary, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100), // padding for bottom nav
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicChart(List<Task> tasks) {
    // Get past 7 days ending today
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    final Map<int, int> completionsPerDay = {};
    for (int i = 6; i >= 0; i--) {
      completionsPerDay[i] = 0;
    }

    int maxCompletions = 0;
    for (final t in tasks) {
      if (t.status == TaskStatus.completed && t.completedAt != null) {
        final d = t.completedAt!;
        final cDate = DateTime(d.year, d.month, d.day);
        final diff = today.difference(cDate).inDays;
        if (diff >= 0 && diff <= 6) {
          completionsPerDay[diff] = (completionsPerDay[diff] ?? 0) + 1;
          if (completionsPerDay[diff]! > maxCompletions) {
            maxCompletions = completionsPerDay[diff]!;
          }
        }
      }
    }

    final List<Widget> bars = [];
    final labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      final label = labels[date.weekday - 1]; // weekday is 1-7 (Mon-Sun)
      final count = completionsPerDay[i]!;
      final heightFactor = maxCompletions == 0 ? 0.0 : count / maxCompletions;
      // Ensure a minimum height if there are completions so it's visible, otherwise 0
      final normalizedHeight = count == 0 ? 0.0 : (heightFactor < 0.1 ? 0.1 : heightFactor);
      
      final color = i == 0 ? AppColors.primaryPurple : AppColors.primaryPurpleLight;
      bars.add(_buildBar(label, normalizedHeight, count == 0 ? AppColors.darkTextSecondary : color));
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: bars,
    );
  }

  Widget _buildBar(String day, double heightFactor, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 24,
          height: 120 * heightFactor,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          day,
          style: const TextStyle(color: AppColors.darkTextSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildProgressRow(String label, int count, int total, Color color, Color progressColor) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        ),
        Expanded(
          child: Container(
            height: 12,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                decoration: BoxDecoration(
                  color: progressColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 24,
          child: Text(count.toString(), textAlign: TextAlign.right, style: const TextStyle(color: AppColors.darkTextSecondary, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _QuadrantStat extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _QuadrantStat({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label: $count',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
