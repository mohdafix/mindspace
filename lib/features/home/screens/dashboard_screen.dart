import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/screens/task_detail_screen.dart';
import 'package:mindspace/features/tasks/screens/tasks_screen.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasks = ref.watch(taskListProvider).valueOrNull ?? [];
    final user = ref.watch(authStateProvider).valueOrNull;
    final userName = user?.displayName ?? 'User';

    final stats = ref.watch(taskStatsProvider);


    // Recent Activity (grab the 3 most recently created/completed tasks)
    final recentTasks = List<Task>.from(tasks)
      ..sort(
        (a, b) =>
            (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt),
      );

    // Ensure we remove duplicates (tasks with same id just in case) and take top 3
    final displayRecent = recentTasks.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.primaryPurple,
                          child: Icon(
                            Icons.person,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Good morning, $userName 👋',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            context.push('/settings');
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.settings_outlined,
                              color: AppColors.darkTextSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.task_alt,
                            value: '${stats.activeTasks}',
                            label: 'Active tasks',
                            color: AppColors.accentBlue,
                            filterId: 'all',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.calendar_today,
                            value: '${stats.meetingTasks}',
                            label: 'Meetings',
                            color: AppColors.warning,
                            filterId: 'meetings',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.warning_amber,
                            value: '${stats.overdueCount}',
                            label: 'Overdue',
                            color: AppColors.error,
                            filterId: 'overdue',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickViewCard(
                            icon: Icons.grid_view_rounded,
                            label: 'Matrix',
                            color: AppColors.primaryPurpleLight,
                            route: '/matrix',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickViewCard(
                            icon: Icons.insights_rounded,
                            label: 'Insights',
                            color: AppColors.accentBlue,
                            route: '/insights',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickViewCard(
                            icon: Icons.psychology_rounded,
                            label: 'Mind',
                            color: AppColors.success,
                            route: '/mind',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Attention Required',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.darkSurfaceLight,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          _GlanceItem(
                            icon: Icons.assignment_late,
                            label: 'Due Today',
                            value: '${stats.dueTodayCount}',
                            color: AppColors.error,
                            filterId: 'deadlines',
                          ),
                          const SizedBox(height: 16),
                          _GlanceItem(
                            icon: Icons.loop,
                            label: 'Follow-ups',
                            value: '${stats.followUpCount}',
                            color: AppColors.primaryPurpleLight,
                            filterId: 'follow_ups',
                          ),
                          const SizedBox(height: 16),
                          _GlanceItem(
                            icon: Icons.hourglass_empty,
                            label: 'Waiting For',
                            value: '${stats.waitingForCount}',
                            color: AppColors.accentBlue,
                            filterId: 'waiting',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Activity',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TasksScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'View all',
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.darkSurfaceLight,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: displayRecent.isEmpty
                            ? [
                                const Text(
                                  'No recent activity.',
                                  style: TextStyle(
                                    color: AppColors.darkTextSecondary,
                                  ),
                                ),
                              ]
                            : displayRecent.map((t) {
                                final isDone = t.status == TaskStatus.completed;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              TaskDetailScreen(taskId: t.id),
                                        ),
                                      );
                                    },
                                    child: _ActivityItem(
                                      icon: isDone
                                          ? Icons.check_circle
                                          : Icons.add_circle,
                                      title: t.title,
                                      subtitle: isDone ? 'Completed' : 'Added',
                                      color: isDone
                                          ? AppColors.success
                                          : AppColors.accentBlue,
                                    ),
                                  ),
                                );
                              }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryPurple.withValues(alpha: 0.3),
                            AppColors.darkSurfaceLight,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.format_quote,
                            color: AppColors.primaryPurpleLight,
                            size: 32,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Small daily progress leads to big results.',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickViewCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String route;

  const _QuickViewCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        context.push(route);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.darkSurfaceLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final String? filterId;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.filterId,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (filterId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TasksScreen(initialFilter: filterId),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.darkSurfaceLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 8),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.darkTextSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _GlanceItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? filterId;

  const _GlanceItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.filterId,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (filterId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TasksScreen(initialFilter: filterId),
            ),
          );
        }
      },
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Text(
            label,
            style: const TextStyle(fontSize: 16, color: Colors.white),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.darkTextSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
