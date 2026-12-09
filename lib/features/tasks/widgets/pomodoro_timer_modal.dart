import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';

class PomodoroTimerModal extends ConsumerStatefulWidget {
  final Task task;

  const PomodoroTimerModal({super.key, required this.task});

  static void show(BuildContext context, Task task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PomodoroTimerModal(task: task),
    );
  }

  @override
  ConsumerState<PomodoroTimerModal> createState() => _PomodoroTimerModalState();
}

class _PomodoroTimerModalState extends ConsumerState<PomodoroTimerModal> {
  static const int _pomodoroMinutes = 25;
  int _secondsRemaining = _pomodoroMinutes * 60;
  bool _isRunning = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    setState(() {
      if (_isRunning) {
        _timer?.cancel();
        _isRunning = false;
      } else {
        _isRunning = true;
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            if (_secondsRemaining > 0) {
              _secondsRemaining--;
            } else {
              _timer?.cancel();
              _isRunning = false;
              _saveProgress(_pomodoroMinutes);
            }
          });
        });
      }
    });
  }

  void _saveProgress(int elapsedSessionMinutes) {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    
    final updatedTask = widget.task.copyWith(
      elapsedMinutes: widget.task.elapsedMinutes + elapsedSessionMinutes,
    );
    ref.read(taskRepositoryProvider).updateTask(userId, updatedTask);
  }

  void _stopAndSave() {
    final sessionSeconds = (_pomodoroMinutes * 60) - _secondsRemaining;
    final sessionMinutes = sessionSeconds ~/ 60;
    if (sessionMinutes > 0) {
      _saveProgress(sessionMinutes);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minutesStr = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secondsStr = (_secondsRemaining % 60).toString().padLeft(2, '0');

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.all(32),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Focus Time',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.task.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 40),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 240,
                  height: 240,
                  child: CircularProgressIndicator(
                    value: _secondsRemaining / (_pomodoroMinutes * 60),
                    strokeWidth: 12,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    color: theme.colorScheme.primary,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '$minutesStr:$secondsStr',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _stopAndSave,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop & Save'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: _toggleTimer,
                  icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                  label: Text(_isRunning ? 'Pause' : 'Start'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
