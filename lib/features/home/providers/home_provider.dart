import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

class HomeData {
  final int taskCount;
  final int followUpCount;
  final int waitingCount;
  final int importantCount;
  final int todayCount;
  final int quoteCount;
  final int deferredTotal;
  final int completedToday;
  final int totalToday;
  final List<Task> followUpTasks;

  const HomeData({
    this.taskCount = 0,
    this.followUpCount = 0,
    this.waitingCount = 0,
    this.importantCount = 0,
    this.todayCount = 0,
    this.quoteCount = 0,
    this.deferredTotal = 0,
    this.completedToday = 0,
    this.totalToday = 0,
    this.followUpTasks = const [],
  });

  factory HomeData.fromTasks(List<Task> tasks) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    bool isActive(Task t) =>
        t.status != TaskStatus.completed && t.status != TaskStatus.cancelled;
        
    bool isDueToday(Task t) =>
        t.dueDate != null &&
        DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day).isAtSameMomentAs(today);

    final active = tasks.where(isActive).toList();
    
    // Gamification metrics
    final tasksDueToday = tasks.where(isDueToday).toList();
    final totalTodayCount = tasksDueToday.length;
    final completedTodayCount = tasksDueToday.where((t) => t.status == TaskStatus.completed).length;

    final followUps = active
        .where((t) => t.type == TaskType.followUp || t.status == TaskStatus.waiting)
        .toList()
      ..sort((a, b) {
        if (a.dueDate == null && b.dueDate == null) return 0;
        if (a.dueDate == null) return 1;
        if (b.dueDate == null) return -1;
        return a.dueDate!.compareTo(b.dueDate!);
      });

    return HomeData(
      taskCount: active.length,
      followUpCount: followUps.length,
      waitingCount: active.where((t) => t.status == TaskStatus.waiting).length,
      importantCount: active
          .where((t) =>
              t.priority == TaskPriority.high || t.priority == TaskPriority.urgent)
          .length,
      todayCount: active.where(isDueToday).length,
      quoteCount: active
          .where((t) =>
              t.quoteStatus == QuoteStatus.sent ||
              t.quoteStatus == QuoteStatus.followUp)
          .length,
      deferredTotal: active.fold<int>(0, (sum, t) => sum + t.deferredCount),
      completedToday: completedTodayCount,
      totalToday: totalTodayCount,
      followUpTasks: followUps,
    );
  }
}

/// The 3 most urgent active tasks due today (or overdue).
final todayThreeProvider = Provider<List<Task>>((ref) {
  final tasksAsync = ref.watch(taskListProvider);
  final tasks = tasksAsync.valueOrNull ?? const [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final todayEnd = today.add(const Duration(days: 1));

  final eligible = tasks.where((t) {
    if (t.status == TaskStatus.completed || t.status == TaskStatus.cancelled) return false;
    final due = t.dueDate;
    if (due == null) return false;
    return due.isBefore(todayEnd);
  }).toList();

  int rank(Task t) => switch (t.priority) {
        TaskPriority.urgent => 0,
        TaskPriority.high => 1,
        TaskPriority.medium => 2,
        TaskPriority.low => 3,
      };

  eligible.sort((a, b) {
    final byPriority = rank(a).compareTo(rank(b));
    if (byPriority != 0) return byPriority;
    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue == null && bDue == null) return 0;
    if (aDue == null) return 1;
    if (bDue == null) return -1;
    return aDue.compareTo(bDue);
  });

  return eligible.take(3).toList();
});

/// Active "bills": payment tasks still open, ordered by due date
/// (soonest first, undated last).
final upcomingBillsProvider = Provider<List<Task>>((ref) {
  final tasksAsync = ref.watch(taskListProvider);
  final tasks = tasksAsync.valueOrNull ?? const [];

  final bills = tasks
      .where((t) =>
          t.type == TaskType.payment &&
          t.status != TaskStatus.completed &&
          t.status != TaskStatus.cancelled)
      .toList();

  bills.sort((a, b) {
    if (a.dueDate == null && b.dueDate == null) return 0;
    if (a.dueDate == null) return 1;
    if (b.dueDate == null) return -1;
    return a.dueDate!.compareTo(b.dueDate!);
  });

  return bills;
});

/// Aggregates the home dashboard from the user's real tasks.
final homeDataProvider = Provider<AsyncValue<HomeData>>((ref) {
  final tasksAsync = ref.watch(taskListProvider);
  return tasksAsync.whenData(HomeData.fromTasks);
});