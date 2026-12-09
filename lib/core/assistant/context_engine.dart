import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

/// Aggregated context about the user's current situation.
///
/// This is a domain object, not tied to any AI provider. It contains
/// the relevant slices of application state that the assistant needs
/// to reason about the user's request.
///
/// Designed for future expansion — new fields can be added for
/// pipeline, calendar, follow-ups, documents, etc. without breaking
/// existing consumers.
class AssistantContext {
  final DateTime now;
  final List<Task> todayTasks;
  final List<Task> overdueTasks;
  final List<Task> upcomingTasks;
  final List<Task> waitingTasks;
  final List<Map<String, dynamic>> recentMemories;

  /// Short-lived focus state (NOT persisted to Firestore).
  final String? currentFocus;

  const AssistantContext({
    required this.now,
    this.todayTasks = const [],
    this.overdueTasks = const [],
    this.upcomingTasks = const [],
    this.waitingTasks = const [],
    this.recentMemories = const [],
    this.currentFocus,
  });

  /// Formats the context as a compact text block for the LLM system prompt.
  /// Only includes non-empty sections to save tokens.
  String toPromptBlock() {
    final buffer = StringBuffer();
    buffer.writeln('Current date/time: ${now.toIso8601String()}');

    if (currentFocus != null) {
      final focusedTask = todayTasks.followedBy(overdueTasks).followedBy(upcomingTasks).followedBy(waitingTasks).where((t) => t.id == currentFocus).firstOrNull;
      if (focusedTask != null) {
        buffer.writeln('\nCurrent focus (Recent Task):');
        buffer.writeln('- ID: ${focusedTask.id}');
        buffer.writeln('- Title: ${focusedTask.title}');
        buffer.writeln('- Status: ${focusedTask.status.name}');
        if (focusedTask.dueDate != null) buffer.writeln('- Due: ${focusedTask.dueDate!.toIso8601String()}');
      } else {
        buffer.writeln('\nCurrent focus ID: $currentFocus');
      }
    }

    if (todayTasks.isNotEmpty) {
      buffer.writeln('\nTasks due today (${todayTasks.length}):');
      for (final t in todayTasks.take(10)) {
        buffer.writeln('- [${t.id}] ${t.title} (${t.priority.name}, ${t.type.name})');
      }
    }

    if (overdueTasks.isNotEmpty) {
      buffer.writeln('\nOverdue tasks (${overdueTasks.length}):');
      for (final t in overdueTasks.take(10)) {
        final due = t.dueDate?.toIso8601String() ?? '?';
        buffer.writeln('- [${t.id}] ${t.title} (due: $due)');
      }
    }

    if (waitingTasks.isNotEmpty) {
      buffer.writeln('\nWaiting on (${waitingTasks.length}):');
      for (final t in waitingTasks.take(10)) {
        final waitingFor = t.waitingFor ?? 'someone';
        buffer.writeln('- [${t.id}] ${t.title} (waiting for: $waitingFor)');
      }
    }

    if (recentMemories.isNotEmpty) {
      buffer.writeln('\nRecent memories (${recentMemories.length}):');
      for (final m in recentMemories.take(15)) {
        final title = m['title'] as String? ?? 'Untitled';
        final content = m['content'] as String?;
        buffer.writeln(content != null && content.isNotEmpty
            ? '- $title: $content'
            : '- $title');
      }
    }

    return buffer.toString();
  }
}

/// Retrieves relevant application state for the assistant.
///
/// The [ContextEngine] reads from existing Riverpod providers — it does
/// NOT query Firestore directly. This keeps the context layer as a
/// consumer of the domain layer, not a parallel data access path.
///
/// Future expansion points (designed but not yet implemented):
/// - Entity search (people, projects, organisations)
/// - Relationship relevance (task→project, person→organisation)
/// - Pipeline state
/// - Calendar events
/// - Conversation history
/// - Semantic search / embeddings
class ContextEngine {
  final Ref _ref;

  /// Short-lived focus state. Session-only, NOT persisted to Firestore.
  String? _currentFocus;

  ContextEngine(this._ref);

  /// Set the user's current focus (e.g., "Sunray quotation").
  void setFocus(String? focus) => _currentFocus = focus;

  /// Clear the current focus.
  void clearFocus() => _currentFocus = null;

  /// Gather context relevant to the user's input.
  ///
  /// [userInput] is optional and can be used in future versions for
  /// semantic relevance filtering.
  Future<AssistantContext> gather({String? userInput}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayEnd = today.add(const Duration(days: 1));
    final weekEnd = today.add(const Duration(days: 7));

    // Read from existing providers (already cached by Riverpod)
    final allTasks = _ref.read(taskListProvider).valueOrNull ?? const <Task>[];
    final memories = _ref.read(memoriesProvider).valueOrNull ?? const <Map<String, dynamic>>[];

    final active = allTasks.where((t) =>
        t.status != TaskStatus.completed &&
        t.status != TaskStatus.cancelled).toList();

    // Temporal relevance
    final todayTasks = active.where((t) {
      if (t.dueDate == null) return false;
      return t.dueDate!.isAfter(today.subtract(const Duration(seconds: 1))) &&
             t.dueDate!.isBefore(todayEnd);
    }).toList();

    final overdueTasks = active.where((t) {
      if (t.dueDate == null) return false;
      return t.dueDate!.isBefore(today);
    }).toList();

    final upcomingTasks = active.where((t) {
      if (t.dueDate == null) return false;
      return t.dueDate!.isAfter(todayEnd) && t.dueDate!.isBefore(weekEnd);
    }).toList();

    // State relevance
    final waitingTasks = active.where((t) =>
        t.status == TaskStatus.waiting ||
        t.type == TaskType.followUp).toList();

    return AssistantContext(
      now: now,
      todayTasks: todayTasks,
      overdueTasks: overdueTasks,
      upcomingTasks: upcomingTasks,
      waitingTasks: waitingTasks,
      recentMemories: memories.take(20).toList(),
      currentFocus: _currentFocus,
    );
  }
}
