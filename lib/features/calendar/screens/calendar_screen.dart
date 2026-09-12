import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(taskListProvider);
    final tasks = tasksAsync.valueOrNull ?? const <Task>[];

    Map<DateTime, List<Task>> tasksByDay() {
      final map = <DateTime, List<Task>>{};
      for (final task in tasks) {
        final due = task.dueDate;
        if (due == null || task.status == TaskStatus.completed) continue;
        final day = DateTime(due.year, due.month, due.day);
        map.putIfAbsent(day, () => []).add(task);
      }
      return map;
    }

    final eventsByDay = tasksByDay();
    final selected = _selectedDay ?? DateTime.now();
    final selectedDay = DateTime(selected.year, selected.month, selected.day);
    final selectedTasks = eventsByDay[selectedDay] ?? const <Task>[];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Calendar',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            TableCalendar<Task>(
              firstDay: DateTime.utc(2020, 10, 16),
              lastDay: DateTime.utc(2030, 3, 14),
              focusedDay: _focusedDay,
              eventLoader: (day) => eventsByDay[day] ?? const <Task>[],
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              calendarStyle: const CalendarStyle(
                defaultTextStyle: TextStyle(color: Colors.white),
                weekendTextStyle: TextStyle(color: Colors.white70),
                outsideTextStyle: TextStyle(color: Colors.white38),
                selectedDecoration: BoxDecoration(
                  color: Color(0xFF9D4EDD),
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0xFF9D4EDD), width: 2),
                  ),
                ),
                markerDecoration: BoxDecoration(
                  color: Color(0xFF9D4EDD),
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleTextStyle: TextStyle(color: Colors.white, fontSize: 18),
                leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
                rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
              ),
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: TextStyle(color: Colors.white54),
                weekendStyle: TextStyle(color: Colors.white54),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.event_note, size: 18, color: Color(0xFF9D4EDD)),
                  const SizedBox(width: 8),
                  Text(
                    '${selectedDay.day}/${selectedDay.month}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${selectedTasks.length} task${selectedTasks.length == 1 ? '' : 's'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: tasksAsync.isLoading && tasks.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF9D4EDD)))
                  : selectedTasks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event_note,
                                size: 56,
                                color: Colors.white.withOpacity(0.2),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No tasks due this day',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tap + on the Tasks tab to create one',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white54,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                          itemCount: selectedTasks.length,
                          itemBuilder: (context, index) {
                            final task = selectedTasks[index];
                            return Card(
                              color: const Color(0xFF12121A),
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                title: Text(
                                  task.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${task.type.name} • ${task.priority.name}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                                leading: Icon(
                                  Icons.circle,
                                  size: 10,
                                  color: task.priority == TaskPriority.urgent
                                      ? Colors.redAccent
                                      : task.priority == TaskPriority.high
                                          ? Colors.orange
                                          : Colors.blueGrey,
                                ),
                                onTap: () => context.push('/tasks/${task.id}'),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}