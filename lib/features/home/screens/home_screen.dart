import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/core/widgets/empty_state.dart';
import 'package:mindspace/core/widgets/loading_shimmer.dart';
import 'package:mindspace/core/widgets/section_header.dart';
import 'package:mindspace/core/widgets/capture_bar.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/home/widgets/greeting_header.dart';
import 'package:mindspace/features/home/models/home_section.dart';
import 'package:mindspace/features/home/providers/home_layout_provider.dart';
import 'package:mindspace/features/home/widgets/mind_status_card.dart';
import 'package:mindspace/features/home/widgets/stat_card.dart';
import 'package:mindspace/features/home/widgets/follow_up_list.dart';
import 'package:mindspace/features/home/widgets/bills_card.dart';
import 'package:mindspace/features/home/providers/home_provider.dart';
import 'package:mindspace/features/planner/widgets/daily_planner_card.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final homeDataAsync = ref.watch(homeDataProvider);
    final homeData = homeDataAsync.valueOrNull ?? const HomeData();

    final user = ref.watch(authStateProvider).valueOrNull;
    final displayName = (user != null &&
            user.displayName != null &&
            user.displayName!.isNotEmpty)
        ? user.displayName!
        : (user?.email?.split('@').first ?? 'User');

    final todayThree = ref.watch(todayThreeProvider);

    final homeSectionOrder =
        ref.watch(homeSectionOrderProvider).valueOrNull ?? HomeSection.defaultOrder;

    final followUpItems = homeData.followUpTasks
        .map<FollowUpItem>((t) {
          String? subtitle;
          if (t.dueDate != null) {
            subtitle = 'Due ${AppDateUtils.formatRelative(t.dueDate!)}';
          } else if (t.waitingFor != null && t.waitingFor!.isNotEmpty) {
            subtitle = 'Waiting for ${t.waitingFor}';
          }
          return FollowUpItem(title: t.title, subtitle: subtitle);
        })
        .toList();

    Future<void> onRefresh() async {
      ref.invalidate(taskListProvider);
      ref.invalidate(todayTasksProvider);
      await ref.read(taskListProvider.future);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: const Color(0xFF9D4EDD),
          backgroundColor: const Color(0xFF1A1A24),
          onRefresh: onRefresh,
          child: homeDataAsync.isLoading && homeDataAsync.hasValue == false
              ? const _HomeSkeleton()
              : CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Greeting Header
                    SliverToBoxAdapter(
                      child: GreetingHeader(
                        name: displayName,
                        subtitle: '"Let\'s get a few things off your mind."',
                        trailing: IconButton(
                          icon: const Icon(Icons.tune, color: Colors.white54),
                          tooltip: 'Customize home',
                          onPressed: () => context.push('/settings/home'),
                        ),
                      ),
                    ),

                    // Arranged sections
                    ..._sectionSlivers(
                      context,
                      ref,
                      theme,
                      homeData,
                      todayThree,
                      followUpItems,
                      homeSectionOrder,
                    ),

                    // Capture Bar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: const CaptureBar(),
                      ),
                    ),

                    // Bottom padding for nav bar
                    const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
                  ],
                ),
        ),
      ),
    );
  }

  /// Builds the orderable home sections as slivers, in the user's chosen order.
  List<Widget> _sectionSlivers(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    HomeData homeData,
    List<Task> todayThree,
    List<FollowUpItem> followUpItems,
    List<HomeSection> order,
  ) {
    final slivers = <Widget>[];
    for (final section in order) {
      switch (section) {
        case HomeSection.mindStatus:
          slivers.add(
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: MindStatusCard(
                  taskCount: homeData.taskCount,
                  followUpCount: homeData.followUpCount,
                  waitingCount: homeData.waitingCount,
                  onTap: () => context.go('/tasks'),
                ),
              ),
            ),
          );
        case HomeSection.stats:
          slivers.add(
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        count: homeData.importantCount,
                        label: 'Important',
                        color: theme.colorScheme.error,
                        icon: Icons.priority_high_rounded,
                        onTap: () => context.go('/tasks'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        count: homeData.todayCount,
                        label: 'Today',
                        color: theme.colorScheme.primary,
                        icon: Icons.today_rounded,
                        onTap: () => context.go('/tasks'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        count: homeData.quoteCount,
                        label: 'Quotes',
                        color: const Color(0xFFF4A951),
                        icon: Icons.request_quote_rounded,
                        onTap: () => context.go('/tasks'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        case HomeSection.todayThree:
          slivers.add(
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: 16, right: 16, top: 16),
                child: SectionHeader(title: 'Today\'s 3'),
              ),
            ),
          );
          if (todayThree.isEmpty) {
            slivers.add(
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: EmptyState(
                    icon: Icons.filter_alt_off,
                    title: 'No focus tasks due today',
                    subtitle:
                        'Tasks due today or overdue will appear here. Pick 3 to focus on.',
                  ),
                ),
              ),
            );
          } else {
            slivers.add(
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _TodayThreeList(tasks: todayThree),
                ),
              ),
            );
          }
        case HomeSection.bills:
          slivers.add(
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: BillsSection(),
              ),
            ),
          );
        case HomeSection.planner:
          slivers.add(
            const SliverToBoxAdapter(
              child: DailyPlannerSection(
                title: 'AI Planner',
                child: DailyPlannerCard(),
              ),
            ),
          );
        case HomeSection.followUps:
          slivers.add(
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: 16, right: 16, top: 16),
                child: SectionHeader(title: 'Follow Ups'),
              ),
            ),
          );
          if (followUpItems.isEmpty) {
            slivers.add(
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: EmptyState(
                    icon: Icons.event_note,
                    title: 'Nothing to follow up',
                    subtitle: 'Capture a task or a message and it will show up here.',
                  ),
                ),
              ),
            );
          } else {
            slivers.add(
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FollowUpList(
                    items: followUpItems,
                    onItemTap: (index) {
                      final task = homeData.followUpTasks[index];
                      context.push('/tasks/${task.id}');
                    },
                  ),
                ),
              ),
            );
          }
      }
    }
    return slivers;
  }
}

class _TodayThreeList extends ConsumerWidget {
  final List<Task> tasks;

  const _TodayThreeList({required this.tasks});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (int i = 0; i < tasks.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Colors.white10),
            _TodayThreeRow(
              rank: i + 1,
              task: tasks[i],
              onComplete: userId == null
                  ? null
                  : () async {
                      await ref
                          .read(taskRepositoryProvider)
                          .completeTask(userId, tasks[i].id);
                      ref.invalidate(taskListProvider);
                      ref.invalidate(todayTasksProvider);
                    },
              onTap: () => context.push('/tasks/${tasks[i].id}'),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayThreeRow extends StatelessWidget {
  final int rank;
  final Task task;
  final VoidCallback? onComplete;
  final VoidCallback onTap;

  const _TodayThreeRow({
    required this.rank,
    required this.task,
    required this.onComplete,
    required this.onTap,
  });

  static const _rankColors = [
    Color(0xFFE53935),
    Color(0xFFF4A951),
    Color(0xFF9D4EDD),
  ];

  @override
  Widget build(BuildContext context) {
    final rankColor = _rankColors[(rank - 1) % _rankColors.length];
    final overdue = task.dueDate != null &&
        task.dueDate!.isBefore(DateTime.now());
    final duplicate = task.deferredCount > 0;

    String subtitle;
    if (task.dueDate != null) {
      subtitle = 'Due ${AppDateUtils.formatRelative(task.dueDate!)}';
    } else {
      subtitle = task.priority.name.toUpperCase();
    }
    if (duplicate) {
      subtitle = '$subtitle · deferred ×${task.deferredCount}';
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: rankColor.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: rankColor),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$rank',
                  style: TextStyle(
                    color: rankColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: overdue
                            ? Colors.redAccent
                            : duplicate
                                ? Colors.orangeAccent
                                : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (task.reminderDate != null)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.notifications, color: Colors.white38, size: 16),
                ),
              InkWell(
                onTap: onComplete,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white38,
                    size: 18,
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

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 12),
        const LoadingShimmer(width: 180, height: 20, borderRadius: 8),
        const SizedBox(height: 6),
        const LoadingShimmer(width: 240, height: 14, borderRadius: 8),
        const SizedBox(height: 24),
        const LoadingShimmer(width: double.infinity, height: 90, borderRadius: 16),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(child: LoadingShimmer(width: double.infinity, height: 70, borderRadius: 16)),
            SizedBox(width: 12),
            Expanded(child: LoadingShimmer(width: double.infinity, height: 70, borderRadius: 16)),
          ],
        ),
        const SizedBox(height: 16),
        const LoadingShimmer(width: double.infinity, height: 120, borderRadius: 16),
        const SizedBox(height: 16),
        const LoadingShimmer(width: double.infinity, height: 160, borderRadius: 16),
      ],
    );
  }
}
