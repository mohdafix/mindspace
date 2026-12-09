import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/models/project_flow_model.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/core/models/tracker_entry_model.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/core/widgets/task_card.dart';
import 'package:mindspace/features/tasks/screens/task_detail_screen.dart';
import 'package:mindspace/features/tasks/screens/create_task_screen.dart';
import 'package:mindspace/features/projects/screens/project_flow_editor_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/features/projects/screens/add_tracker_sheet.dart';
import 'package:mindspace/features/projects/screens/entry_edit_sheet.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';

class ProjectDetailScreen extends ConsumerWidget {
  final Project project;

  const ProjectDetailScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tasksAsync = ref.watch(taskListProvider);
    final flowAsync = ref.watch(projectFlowProvider(project.id));
    final trackersAsync = ref.watch(trackersProvider(project.id));
    final pendingAsync = ref.watch(pendingChangesProvider(project.id));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showProjectOptions(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: project.status.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            project.status.displayName.toUpperCase(),
                            style: TextStyle(
                              color: project.status.color,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      project.name,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (project.client != null && project.client!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(project.client!,
                          style: const TextStyle(
                              color: AppColors.darkTextSecondary, fontSize: 14)),
                    ],
                    if (project.description != null && project.description!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(project.description!,
                          style: const TextStyle(
                              color: AppColors.darkTextSecondary, fontSize: 13)),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: project.progressValue / 100,
                              backgroundColor: AppColors.darkSurfaceLight,
                              valueColor: AlwaysStoppedAnimation<Color>(project.color),
                              minHeight: 8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${project.progressValue.round()}%',
                          style: TextStyle(
                            color: project.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Pending AI Changes Banner
            pendingAsync.when(
              data: (changes) {
                if (changes.isEmpty) return const SliverToBoxAdapter(child: SizedBox());
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.orange, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${changes.length} AI suggestion${changes.length > 1 ? 's' : ''} pending',
                              style: const TextStyle(color: Colors.orange, fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _showPendingChanges(context, ref, changes),
                            child: const Text('Review',
                                style: TextStyle(
                                    color: Colors.orange, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(child: SizedBox()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
            ),

            // Project Flow
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text('Flow',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: AppColors.darkTextSecondary)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => context.push('/projects/${project.id}/flow/edit'),
                      icon: const Icon(Icons.edit_outlined,
                          size: 14, color: AppColors.darkTextSecondary),
                      label: const Text('Edit',
                          style: TextStyle(
                              color: AppColors.darkTextSecondary, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: flowAsync.when(
                data: (stages) => stages.isEmpty
                    ? Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: const Text('No flow stages.',
                            style: TextStyle(
                                color: AppColors.darkTextSecondary, fontSize: 13)))
                    : _FlowRow(stages: stages),
                loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator()),
                error: (_, __) => const SizedBox(),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // Trackers
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text('Trackers',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: AppColors.darkTextSecondary)),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            trackersAsync.when(
              data: (trackers) {
                if (trackers.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: _EmptyTrackersCard(
                          onAddTracker: () => _openAddTracker(context, ref)),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) =>
                        _TrackerCard(tracker: trackers[i], projectId: project.id),
                    childCount: trackers.length,
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator())),
              error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Error: $e',
                          style: const TextStyle(color: Colors.red)))),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: trackersAsync.maybeWhen(
                  data: (trackers) => trackers.isNotEmpty
                      ? OutlinedButton.icon(
                          onPressed: () => _openAddTracker(context, ref),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Tracker'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryPurple,
                            side: const BorderSide(color: AppColors.primaryPurple),
                          ),
                        )
                      : const SizedBox(),
                  orElse: () => const SizedBox(),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 20)),

            // Tasks
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Tasks',
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: AppColors.darkTextSecondary)),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            tasksAsync.when(
              data: (allTasks) {
                final projectTasks = allTasks
                    .where((t) =>
                        t.projectId == project.id &&
                        t.status != TaskStatus.completed)
                    .toList();
                if (projectTasks.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: const Text('No active tasks.',
                          style: TextStyle(
                              color: AppColors.darkTextSecondary, fontSize: 13)),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => TaskCard(
                      task: projectTasks[i],
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) =>
                              TaskDetailScreen(taskId: projectTasks[i].id),
                        ),
                      ),
                    ),
                    childCount: projectTasks.length,
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: LinearProgressIndicator())),
              error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: const Text('Error loading tasks',
                          style: TextStyle(color: Colors.red)))),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CreateTaskScreen(
                initialProjectId: project.id,
                initialProjectName: project.name,
              ),
            ),
          ),
          backgroundColor: project.color,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  void _openAddTracker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTrackerSheet(projectId: project.id),
    );
  }

  void _showPendingChanges(BuildContext context, WidgetRef ref, List changes) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          _PendingChangesSheet(projectId: project.id, changes: changes),
    );
  }

  void _showProjectOptions(BuildContext context, WidgetRef ref) {
    final userId = ref.read(currentUserIdProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.archive_outlined,
                  color: AppColors.darkTextSecondary),
              title: const Text('Archive Project',
                  style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(ctx);
                if (userId != null) {
                  final repo = ref.read(projectRepositoryProvider);
                  await repo.updateProject(
                    userId,
                    project.copyWith(
                        status: ProjectStatus.archived,
                        updatedAt: DateTime.now()),
                  );
                  ref.invalidate(projectsProvider);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Flow Row

class _FlowRow extends StatelessWidget {
  final List<ProjectFlowStage> stages;
  const _FlowRow({required this.stages});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: stages.length,
        separatorBuilder: (_, __) => const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Icon(Icons.arrow_forward_ios,
                size: 12, color: AppColors.darkTextSecondary),
          ),
        ),
        itemBuilder: (_, i) => _FlowPill(stage: stages[i]),
      ),
    );
  }
}

class _FlowPill extends StatelessWidget {
  final ProjectFlowStage stage;
  const _FlowPill({required this.stage});

  @override
  Widget build(BuildContext context) {
    final isActive = stage.isActive;
    final isCompleted = stage.isCompleted;
    final bgColor = isCompleted
        ? Colors.green
        : isActive
            ? AppColors.primaryPurple
            : AppColors.darkSurfaceLight;
    final textColor =
        (isActive || isCompleted) ? Colors.white : AppColors.darkTextSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: isActive || isCompleted ? 1.0 : 0.5),
        borderRadius: BorderRadius.circular(20),
        border: isActive
            ? Border.all(color: AppColors.primaryPurple, width: 1.5)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCompleted)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.check, size: 12, color: Colors.white),
            )
          else if (isActive)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: 6),
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Colors.white),
            ),
          Text(stage.label,
              style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight:
                      isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}

// Tracker Card

class _TrackerCard extends ConsumerWidget {
  final Tracker tracker;
  final String projectId;
  const _TrackerCard({required this.tracker, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync =
        ref.watch(trackerEntriesProvider((projectId, tracker.id)));

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: AppColors.darkSurfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Row(
          children: [
            Expanded(
              child: Text(tracker.name,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(_formatLabel(tracker.format),
                  style: const TextStyle(
                      color: AppColors.darkTextSecondary, fontSize: 10)),
            ),
            const SizedBox(width: 8),
            Text(
              '${tracker.completionPercent.round()}%',
              style: TextStyle(
                color: tracker.completionPercent >= 100
                    ? Colors.green
                    : AppColors.primaryPurple,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: LinearProgressIndicator(
            value: tracker.completionPercent / 100,
            backgroundColor: AppColors.darkSurface,
            valueColor: AlwaysStoppedAnimation<Color>(
              tracker.completionPercent >= 100
                  ? Colors.green
                  : AppColors.primaryPurple,
            ),
            minHeight: 3,
          ),
        ),
        children: [
          entriesAsync.when(
            data: (entries) {
              if (entries.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Text('No entries yet.',
                          style: TextStyle(
                              color: AppColors.darkTextSecondary, fontSize: 13)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () =>
                            _addEntry(context, ref, entries.length),
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('Add'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryPurple),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  ...entries.map((entry) => _EntryRow(
                        entry: entry,
                        tracker: tracker,
                        projectId: projectId,
                        onTap: () => _editEntry(context, entry),
                      )),
                  Padding(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, bottom: 8, top: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _addEntry(context, ref, entries.length),
                          icon: const Icon(Icons.add, size: 14),
                          label: const Text('Add Entry'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryPurple),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
            loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator()),
            error: (e, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Error: $e',
                    style: const TextStyle(color: Colors.red))),
          ),
        ],
      ),
    );
  }

  String _formatLabel(String format) {
    switch (format) {
      case 'checklist': return 'Checklist';
      case 'status_list': return 'Status List';
      case 'progress_list': return 'Progress';
      case 'table': return 'Table';
      default: return 'Custom';
    }
  }

  void _editEntry(BuildContext context, TrackerEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EntryEditSheet(
        projectId: projectId,
        tracker: tracker,
        entry: entry,
      ),
    );
  }

  Future<void> _addEntry(
      BuildContext context, WidgetRef ref, int currentCount) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final labelCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkSurfaceLight,
        title: const Text('Add Entry', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: labelCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'Entry label',
            labelStyle: TextStyle(color: AppColors.darkTextSecondary),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryPurple),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (confirmed != true || labelCtrl.text.trim().isEmpty) return;
    final now = DateTime.now();
    final repo = ref.read(trackerEntryRepositoryProvider);
    await repo.createEntry(
      userId,
      projectId,
      tracker.id,
      TrackerEntry(
        id: '',
        order: currentCount + 1,
        label: labelCtrl.text.trim(),
        isDone: tracker.format == 'checklist' ? false : null,
        status: (tracker.format == 'status_list' ||
                tracker.format == 'progress_list')
            ? (tracker.statusOptions.isNotEmpty
                ? tracker.statusOptions.first
                : null)
            : null,
        createdAt: now,
        updatedAt: now,
      ),
    );
    ref.invalidate(trackerEntriesProvider((projectId, tracker.id)));
  }
}

// Entry Row

class _EntryRow extends StatelessWidget {
  final TrackerEntry entry;
  final Tracker tracker;
  final String projectId;
  final VoidCallback onTap;
  const _EntryRow(
      {required this.entry,
      required this.tracker,
      required this.projectId,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (tracker.format == 'checklist')
              Icon(
                entry.isDone == true
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 18,
                color: entry.isDone == true
                    ? Colors.green
                    : AppColors.darkTextSecondary,
              )
            else
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _statusColor(entry.status, tracker.statusOptions),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                entry.label,
                style: TextStyle(
                  color: (entry.isDone == true ||
                          (tracker.statusOptions.isNotEmpty &&
                              entry.status == tracker.statusOptions.last))
                      ? AppColors.darkTextSecondary
                      : Colors.white,
                  fontSize: 13,
                  decoration:
                      entry.isDone == true ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (entry.status != null && tracker.format != 'checklist')
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _statusColor(entry.status, tracker.statusOptions)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  entry.status!,
                  style: TextStyle(
                    color: _statusColor(entry.status, tracker.statusOptions),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right,
                size: 16, color: AppColors.darkTextSecondary),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String? status, List<String> options) {
    if (status == null || options.isEmpty) return AppColors.darkTextSecondary;
    final idx = options.indexOf(status);
    if (idx == options.length - 1) return Colors.green;
    if (idx == 0) return AppColors.darkTextSecondary;
    return Colors.orange;
  }
}

// Empty Trackers

class _EmptyTrackersCard extends StatelessWidget {
  final VoidCallback onAddTracker;
  const _EmptyTrackersCard({required this.onAddTracker});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.darkSurfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.primaryPurple.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Icon(Icons.grid_view_outlined,
              size: 32, color: AppColors.darkTextSecondary),
          const SizedBox(height: 12),
          const Text('No trackers yet',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 6),
          const Text(
            'Add a tracker to monitor progress, materials, claims, or anything else.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.darkTextSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onAddTracker,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add Tracker'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// Pending Changes Sheet

class _PendingChangesSheet extends ConsumerWidget {
  final String projectId;
  final List changes;
  const _PendingChangesSheet({required this.projectId, required this.changes});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.darkTextSecondary,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Text('AI Suggestions',
              style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Review and accept or reject each suggestion.',
              style:
                  TextStyle(color: AppColors.darkTextSecondary, fontSize: 13)),
          const SizedBox(height: 16),
          ...changes.map((change) => _PendingChangeCard(
              change: change, projectId: projectId)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _PendingChangeCard extends ConsumerWidget {
  final dynamic change;
  final String projectId;
  const _PendingChangeCard({required this.change, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      color: AppColors.darkSurfaceLight,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(change.description as String? ?? '',
                style: const TextStyle(color: Colors.white, fontSize: 13)),
            const SizedBox(height: 4),
            Text(change.aiReasoning as String? ?? '',
                style: const TextStyle(
                    color: AppColors.darkTextSecondary,
                    fontSize: 12,
                    fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () async {
                    final userId = ref.read(currentUserIdProvider);
                    if (userId == null) return;
                    final repo = ref.read(aiSessionRepositoryProvider);
                    await repo.resolvePendingChange(
                        userId,
                        projectId,
                        change.id as String,
                        change.id as String,
                        false);
                    ref.invalidate(pendingChangesProvider(projectId));
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Ignore',
                      style: TextStyle(color: AppColors.darkTextSecondary)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    final userId = ref.read(currentUserIdProvider);
                    if (userId == null) return;
                    final repo = ref.read(aiSessionRepositoryProvider);
                    await repo.resolvePendingChange(
                        userId,
                        projectId,
                        change.id as String,
                        change.id as String,
                        true);
                    ref.invalidate(pendingChangesProvider(projectId));
                    if (context.mounted) Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple),
                  child: const Text('Update',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
