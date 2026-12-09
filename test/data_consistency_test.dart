import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';

void main() {
  group('Task Data Consistency', () {
    test('effectiveQuadrant is derived correctly from priority and dueDate', () {
      final now = DateTime.now();

      // 1. High Priority + Due Tomorrow = Urgent & Important = Do First
      final doFirstTask = Task(
        id: '1',
        title: 'Do First',
        createdAt: now,
        priority: TaskPriority.high,
        dueDate: now.add(const Duration(days: 1)),
      );
      expect(doFirstTask.effectiveQuadrant, EisenhowerQuadrant.doFirst);

      // 2. High Priority + No Due Date = Not Urgent & Important = Schedule
      final scheduleTask = Task(
        id: '2',
        title: 'Schedule',
        createdAt: now,
        priority: TaskPriority.high,
      );
      expect(scheduleTask.effectiveQuadrant, EisenhowerQuadrant.schedule);

      // 3. Low Priority + Due Today = Urgent & Not Important = Delegate
      final delegateTask = Task(
        id: '3',
        title: 'Delegate',
        createdAt: now,
        priority: TaskPriority.low,
        dueDate: now,
      );
      expect(delegateTask.effectiveQuadrant, EisenhowerQuadrant.delegate);

      // 4. Low Priority + No Due Date = Not Urgent & Not Important = Eliminate
      final eliminateTask = Task(
        id: '4',
        title: 'Eliminate',
        createdAt: now,
        priority: TaskPriority.low,
      );
      expect(eliminateTask.effectiveQuadrant, EisenhowerQuadrant.eliminate);

      // 5. Default Task (Medium, No Due) = Uncategorized (Null)
      final defaultTask = Task(
        id: '5',
        title: 'Default',
        createdAt: now,
        priority: TaskPriority.medium,
      );
      expect(defaultTask.effectiveQuadrant, null);

      // 6. Explicitly set quadrant overrides derived
      final overrideTask = Task(
        id: '6',
        title: 'Override',
        createdAt: now,
        priority: TaskPriority.low,
        manualQuadrant: EisenhowerQuadrant.doFirst,
      );
      expect(overrideTask.effectiveQuadrant, EisenhowerQuadrant.doFirst);
    });

    test('TaskStats computes active, completed, overdue, and dueToday counts correctly', () {
      final now = DateTime.now();
      
      final tasks = [
        Task(id: '1', title: 'Active 1', createdAt: now, dueDate: now.add(const Duration(days: 2))),
        Task(id: '2', title: 'Active 2', createdAt: now, dueDate: now, priority: TaskPriority.high),
        Task(id: '3', title: 'Overdue 1', createdAt: now, dueDate: now.subtract(const Duration(days: 1))),
        Task(id: '4', title: 'Completed', createdAt: now, status: TaskStatus.completed, elapsedMinutes: 30),
      ];

      final container = ProviderContainer(
        overrides: [
          taskListProvider.overrideWith((ref) => tasks),
        ],
      );

      final stats = container.read(taskStatsProvider);

      expect(stats.activeTasks, 3);
      expect(stats.completedTasks, 1);
      expect(stats.overdueCount, 1);
      expect(stats.dueTodayCount, 1);
      expect(stats.highPriority, 1);
      expect(stats.followUpCount, 0);
      expect(stats.waitingForCount, 0);
    });

    test('clearManualQuadrant resets a task to automatic sorting', () {
      final now = DateTime.now();
      final manual = Task(
        id: '1',
        title: 'Manual',
        createdAt: now,
        priority: TaskPriority.low,
        manualQuadrant: EisenhowerQuadrant.doFirst,
      );
      expect(manual.effectiveQuadrant, EisenhowerQuadrant.doFirst);

      // Plain copyWith without the flag must preserve the manual override.
      expect(
        manual.copyWith(title: 'Renamed').manualQuadrant,
        EisenhowerQuadrant.doFirst,
      );

      // With the flag, the override is cleared and derivation takes over.
      final reset = manual.copyWith(clearManualQuadrant: true);
      expect(reset.manualQuadrant, null);
      expect(reset.effectiveQuadrant, EisenhowerQuadrant.eliminate); // low pri, no due
    });

    test('TaskStats quadrant tallies mirror effectiveQuadrant for active tasks', () {
      final now = DateTime.now();

      final tasks = [
        // Do First: high priority + due tomorrow
        Task(id: '1', title: 'DoFirst', createdAt: now, priority: TaskPriority.high, dueDate: now.add(const Duration(days: 1))),
        // Schedule: high priority, no due date
        Task(id: '2', title: 'Schedule', createdAt: now, priority: TaskPriority.high),
        // Delegate: low priority + due today
        Task(id: '3', title: 'Delegate', createdAt: now, priority: TaskPriority.low, dueDate: now),
        // Eliminate: low priority, no due date
        Task(id: '4', title: 'Eliminate', createdAt: now, priority: TaskPriority.low),
        // Uncategorized: medium, no due date -> counts toward no quadrant
        Task(id: '5', title: 'Uncat', createdAt: now, priority: TaskPriority.medium),
        // Completed -> excluded from quadrant tallies
        Task(id: '6', title: 'Done', createdAt: now, priority: TaskPriority.high, dueDate: now, status: TaskStatus.completed),
      ];

      final container = ProviderContainer(
        overrides: [taskListProvider.overrideWith((ref) => tasks)],
      );
      final stats = container.read(taskStatsProvider);

      expect(stats.doFirstCount, 1);
      expect(stats.scheduleCount, 1);
      expect(stats.delegateCount, 1);
      expect(stats.eliminateCount, 1);
    });
  });
}
