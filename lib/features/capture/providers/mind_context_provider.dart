import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

/// Builds a flattened list of "mind context" hints from the user's saved
/// memories and active tasks, used to ground AI capture and chat responses.
List<String> buildMindContext(Ref ref) {
  final hints = <String>[];

  final memories = ref.read(memoriesProvider).valueOrNull ?? const [];
  for (final m in memories) {
    final title = m['title'];
    final content = m['content'];
    if (title is String) {
      hints.add(content is String && content.isNotEmpty
          ? '[memory] $title: $content'
          : '[memory] $title');
    }
    if (hints.length >= 100) break;
  }

  final tasks = ref.read(taskListProvider).valueOrNull ?? const [];
  final active = tasks
      .where((t) => t.status != TaskStatus.completed && t.status != TaskStatus.cancelled)
      .take(60);
  for (final t in active) {
    final due = t.dueDate != null ? t.dueDate!.toIso8601String() : 'no due';
    hints.add('[task] ${t.title} (priority=${t.priority.name}, type=${t.type.name}, due=$due)');
    if (hints.length >= 100) break;
  }

  return hints;
}

/// Recomputes the mind-context hints whenever memories/tasks change.
final mindContextProvider = Provider<List<String>>((ref) {
  ref.watch(memoriesProvider);
  ref.watch(taskListProvider);
  return buildMindContext(ref);
});