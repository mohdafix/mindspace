import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/repositories/task_repository.dart';

final taskRepositoryProvider = Provider<TaskRepository>((ref) => TaskRepository());

/// Fetches all tasks for the current user.
/// Re-fetches when invalidated.
final taskListProvider = FutureProvider<List<Task>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];
  final repo = ref.read(taskRepositoryProvider);
  return repo.getTasks(userId);
});

/// Fetches tasks due today.
final todayTasksProvider = FutureProvider<List<Task>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];
  final repo = ref.read(taskRepositoryProvider);
  return repo.getTasksDueToday(userId);
});

/// Fetch a single task.
final taskByIdProvider = FutureProvider.family<Task?, String>((ref, taskId) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  final repo = ref.read(taskRepositoryProvider);
  return repo.getTask(userId, taskId);
});

class TaskStats {
  final int activeTasks;
  final int completedTasks;
  final int overdueCount;
  final int dueTodayCount;
  final int scheduledTodayCount;
  final int highPriority;
  final int meetingTasks;
  final int followUpCount;
  final int waitingForCount;
  final int doFirstCount;
  final int scheduleCount;
  final int delegateCount;
  final int eliminateCount;

  TaskStats({
    required this.activeTasks,
    required this.completedTasks,
    required this.overdueCount,
    required this.dueTodayCount,
    required this.scheduledTodayCount,
    required this.highPriority,
    required this.meetingTasks,
    required this.followUpCount,
    required this.waitingForCount,
    required this.doFirstCount,
    required this.scheduleCount,
    required this.delegateCount,
    required this.eliminateCount,
  });
}

final taskStatsProvider = Provider<TaskStats>((ref) {
  final tasks = ref.watch(taskListProvider).valueOrNull ?? [];
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  
  int active = 0;
  int completed = 0;
  int overdue = 0;
  int dueToday = 0;
  int scheduledToday = 0;
  int highPri = 0;
  int meetings = 0;
  int followUps = 0;
  int waitingFor = 0;
  
  int doFirst = 0;
  int schedule = 0;
  int delegate = 0;
  int eliminate = 0;

  for (final t in tasks) {
    if (t.status == TaskStatus.completed) {
      completed++;
      continue;
    }

    active++;

    if (t.priority == TaskPriority.high || t.priority == TaskPriority.urgent) {
      highPri++;
    }

    if (t.type == TaskType.appointment || t.type == TaskType.call) {
      meetings++;
    }
    
    if (t.type == TaskType.followUp) {
      followUps++;
    }
    
    if (t.status == TaskStatus.waiting) {
      waitingFor++;
    }

    if (t.dueDate != null) {
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      if (due.isBefore(todayStart)) overdue++;
      if (due.isAtSameMomentAs(todayStart)) dueToday++;
    }

    if (t.scheduledDate != null) {
      final sched = DateTime(t.scheduledDate!.year, t.scheduledDate!.month, t.scheduledDate!.day);
      if (sched.isAtSameMomentAs(todayStart)) scheduledToday++;
    }

    // Quadrant tallies mirror the Matrix exactly (active tasks by effectiveQuadrant).
    switch (t.effectiveQuadrant) {
      case EisenhowerQuadrant.doFirst:
        doFirst++;
      case EisenhowerQuadrant.schedule:
        schedule++;
      case EisenhowerQuadrant.delegate:
        delegate++;
      case EisenhowerQuadrant.eliminate:
        eliminate++;
      case null:
        break;
    }
  }

  return TaskStats(
    activeTasks: active,
    completedTasks: completed,
    overdueCount: overdue,
    dueTodayCount: dueToday,
    scheduledTodayCount: scheduledToday,
    highPriority: highPri,
    meetingTasks: meetings,
    followUpCount: followUps,
    waitingForCount: waitingFor,
    doFirstCount: doFirst,
    scheduleCount: schedule,
    delegateCount: delegate,
    eliminateCount: eliminate,
  );
});
