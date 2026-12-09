import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/screens/task_detail_screen.dart';
import 'package:mindspace/features/tasks/screens/tasks_screen.dart';
import 'package:mindspace/features/capture/screens/capture_sheet.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  final TextEditingController _taskController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(taskListProvider);
    final tasks = tasksAsync.valueOrNull ?? [];
    final stats = ref.watch(taskStatsProvider);

    // Filter tasks for selected date
    final now = _selectedDate;

    // Scheduled today and has start time -> goes on timeline
    final timelineTasks = tasks.where((t) {
      if (t.status == TaskStatus.completed) return false;
      if (t.scheduledDate == null || t.startTime == null) return false;
      return t.scheduledDate!.year == now.year &&
          t.scheduledDate!.month == now.month &&
          t.scheduledDate!.day == now.day;
    }).toList();

    // Due today but not scheduled -> show in a side list
    final dueTodayNotScheduled = tasks.where((t) {
      if (t.status == TaskStatus.completed) return false;
      if (t.dueDate == null) return false;
      final isDueToday =
          t.dueDate!.year == now.year &&
          t.dueDate!.month == now.month &&
          t.dueDate!.day == now.day;

      // If it's already scheduled for today, don't duplicate it in the "due today" list
      final isScheduledToday =
          t.scheduledDate != null &&
          t.scheduledDate!.year == now.year &&
          t.scheduledDate!.month == now.month &&
          t.scheduledDate!.day == now.day;

      return isDueToday && !isScheduledToday;
    }).toList();

    // High Impact AI Suggestions removed for V1

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today,
                    color: AppColors.darkTextSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Planner',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.darkTextSecondary,
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.dark(
                                primary: AppColors.primaryPurple,
                                onPrimary: Colors.white,
                                surface: AppColors.darkSurfaceLight,
                                onSurface: Colors.white,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null && picked != _selectedDate) {
                        setState(() {
                          _selectedDate = picked;
                        });
                      }
                    },
                    child: const Icon(
                      Icons.calendar_month,
                      color: AppColors.darkTextSecondary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TasksScreen()),
                      );
                    },
                    child: const Icon(
                      Icons.search,
                      color: AppColors.darkTextSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // Date Label
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Text(
                    DateFormat('EEEE, d MMM').format(now),
                    style: const TextStyle(
                      color: AppColors.darkTextSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.assignment,
                    color: AppColors.darkTextSecondary,
                    size: 16,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Main Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildTimeline(timelineTasks)),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDueToday(dueTodayNotScheduled),
                            const SizedBox(height: 16),
                            _buildSummary(
                              stats.completedTasks,
                              stats.meetingTasks,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Quick Add Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppColors.darkSurfaceLight,
                border: Border(
                  top: BorderSide(color: AppColors.darkSurfaceLight, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_taskController.text.trim().isNotEmpty) {
                          _addTask(_taskController.text.trim());
                          _taskController.clear();
                        }
                      },
                      child: const Icon(
                        Icons.add_circle_outline,
                        color: AppColors.darkTextSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _taskController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: 'Add to timeline...',
                          hintStyle: TextStyle(
                            color: AppColors.darkTextSecondary,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            _addTask(val.trim());
                            _taskController.clear();
                          }
                        },
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        CaptureSheet.show(
                          context,
                          initialMode: CaptureMode.voice,
                        );
                      },
                      child: const Icon(
                        Icons.mic,
                        color: AppColors.darkTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addTask(String title) {
    HapticFeedback.lightImpact();
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final now = DateTime.now();
    // Round up to next hour for default start time
    final start = DateTime(now.year, now.month, now.day, now.hour + 1);
    final newTask = Task(
      id: '',
      title: title,
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      createdAt: DateTime.now(),
      scheduledDate: now,
      startTime: start,
      estimatedMinutes: 60,
    );
    ref.read(taskRepositoryProvider).createTask(userId, newTask);
    ref.invalidate(taskListProvider);
  }

  Widget _buildTimeline(List<Task> tasks, {bool scrollable = true}) {
    const int startHour = 7;
    const int endHour = 18;
    const double hourHeight = 60.0;

    final stack = SizedBox(
      height: (endHour - startHour + 1) * hourHeight,
      child: Stack(
        children: [
          // Background Hours
          Column(
            children: List.generate(endHour - startHour + 1, (index) {
              final hour = startHour + index;
              final timeStr = '${hour.toString().padLeft(2, '0')}:00';
              return SizedBox(
                height: hourHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        timeStr,
                        style: const TextStyle(
                          color: AppColors.darkTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Divider(
                        color: AppColors.darkSurfaceLight,
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          // Tasks
          ...tasks.map((t) {
            final h = t.startTime!.hour;
            final m = t.startTime!.minute;
            if (h < startHour || h > endHour) {
              return const SizedBox.shrink(); // Out of bounds
            }

            final topOffset =
                ((h - startHour) * hourHeight) + ((m / 60) * hourHeight);
            final durationMins = t.estimatedMinutes ?? 60;
            final height = (durationMins / 60) * hourHeight;

            Color bgColor = AppColors.matrixBlueTint;
            Color borderColor = AppColors.matrixBlueBorder;
            IconData icon = Icons.calendar_month;

            if (t.effectiveQuadrant == EisenhowerQuadrant.doFirst) {
              bgColor = AppColors.matrixRedTint;
              borderColor = AppColors.matrixRedBorder;
              icon = Icons.flag;
            } else if (t.effectiveQuadrant == EisenhowerQuadrant.delegate) {
              bgColor = AppColors.matrixYellowTint;
              borderColor = AppColors.matrixYellowBorder;
              icon = Icons.group;
            } else if (t.effectiveQuadrant == EisenhowerQuadrant.eliminate) {
              bgColor = AppColors.matrixPurpleTint;
              borderColor = AppColors.matrixPurpleBorder;
              icon = Icons.delete_outline;
            }

            final endTime = t.startTime!.add(Duration(minutes: durationMins));
            final timeLabel =
                '${t.startTime!.hour.toString().padLeft(2, '0')}:${t.startTime!.minute.toString().padLeft(2, '0')} - ${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}';

            return Positioned(
              top: topOffset,
              left: 48,
              right: 0,
              height: height - 2, // slight margin
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailScreen(taskId: t.id),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    border: Border.all(color: borderColor, width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: Colors.white70, size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              timeLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          // Current Time Indicator
          Builder(
            builder: (context) {
              final now = DateTime.now();
              if (now.hour >= startHour && now.hour <= endHour) {
                final topOffset =
                    ((now.hour - startHour) * hourHeight) +
                    ((now.minute / 60) * hourHeight);
                return Positioned(
                  top: topOffset,
                  left: 40,
                  right: 0,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: Colors.redAccent, thickness: 1),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );

    if (!scrollable) return stack;

    return SingleChildScrollView(child: stack);
  }

  Widget _buildDueToday(List<Task> tasks) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.matrixRedBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DUE TODAY (UNSCHEDULED)',
            style: TextStyle(
              color: AppColors.matrixRedTint,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...tasks.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailScreen(taskId: t.id),
                    ),
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      color: AppColors.matrixRedTint,
                      size: 14,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(int completed, int meetings) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TODAY\'S SUMMARY',
            style: TextStyle(
              color: AppColors.darkTextSecondary,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.check_circle_outline,
            title: 'Completed tasks',
            value: completed.toString(),
          ),
          const SizedBox(height: 8),
          _SummaryRow(
            icon: Icons.groups,
            title: 'Meetings',
            value: meetings.toString(),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.darkTextSecondary, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.darkTextSecondary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
