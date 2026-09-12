import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/services/ai_service.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/planner/repositories/daily_plan_repository.dart';

final dailyPlanRepositoryProvider = Provider<DailyPlanRepository>(
  (ref) => DailyPlanRepository(),
);

/// Builds the "relevant memories" context string from mind provider maps.
List<String> _buildContextHints(Ref ref) {
  final hints = <String>[];
  final memories = ref.read(memoriesProvider).valueOrNull ?? [];
  for (final m in memories) {
    final title = m['title'] as String?;
    final content = m['content'] as String?;
    if (title != null && title.isNotEmpty) {
      hints.add(content != null && content.isNotEmpty ? '$title: $content' : title);
    }
  }
  return hints;
}

/// Generates a daily plan from the user's active tasks and optional context.
class PlanNotifier extends AutoDisposeAsyncNotifier<AiPlanningResult?> {
  PlanMode _mode = PlanMode.ordered;
  bool _includeMemories = true;

  PlanMode get mode => _mode;
  bool get includeMemories => _includeMemories;

  void setMode(PlanMode mode) => _mode = mode;
  void setIncludeMemories(bool value) => _includeMemories = value;

  @override
  Future<AiPlanningResult?> build() async {
    return null;
  }

  Future<AiPlanningResult?> generatePlan({DateTime? targetDate}) async {
    state = const AsyncLoading();
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return null;

    final tasks = ref.read(taskListProvider).valueOrNull ?? <Task>[];
    final activeTasks = tasks
        .where((t) => t.status != TaskStatus.completed && t.status != TaskStatus.cancelled)
        .toList();

    final hints = _includeMemories ? _buildContextHints(ref) : <String>[];

    final aiService = ref.read(aiServiceProvider);
    final request = PlanRequest(
      tasks: activeTasks,
      mode: _mode,
      includeMemories: _includeMemories,
      contextHints: hints,
      targetDate: targetDate,
    );

    try {
      final result = await aiService.planDay(request);
      state = AsyncData(result);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }

  Future<AiPlanningResult?> generateReview({DateTime? targetDate}) async {
    state = const AsyncLoading();
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return null;

    final tasks = ref.read(taskListProvider).valueOrNull ?? <Task>[];
    if (tasks.isEmpty) {
      state = AsyncData(AiPlanningResult(
        observations: const ['No tasks logged today.'],
        suggestions: const ['Capture tomorrow\'s goals to get a useful plan.'],
        mode: PlanMode.ordered,
      ));
      return state.valueOrNull;
    }

    final aiService = ref.read(aiServiceProvider);
    final request = PlanRequest(
      tasks: tasks,
      mode: PlanMode.ordered,
      includeMemories: false,
      targetDate: targetDate,
    );

    try {
      final result = await aiService.reviewDay(request);
      state = AsyncData(result);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      return null;
    }
  }

  Future<void> savePlan({List<PlannedBlock>? blocks}) async {
    final result = state.valueOrNull;
    if (result == null) return;
    final plan = blocks != null ? result.copyWith(plannedBlocks: blocks) : result;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    final repo = ref.read(dailyPlanRepositoryProvider);
    await repo.savePlan(uid, DateTime.now(), plan);
  }
}

final planProvider = AutoDisposeAsyncNotifierProvider<PlanNotifier, AiPlanningResult?>(
  PlanNotifier.new,
);

/// Today's already-saved plan (if the user generated one earlier).
final todayPlanProvider = FutureProvider<AiPlanningResult?>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;
  final repo = ref.watch(dailyPlanRepositoryProvider);
  return repo.getPlanForDate(uid, DateTime.now());
});
