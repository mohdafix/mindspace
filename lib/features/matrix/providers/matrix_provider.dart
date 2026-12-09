import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

final matrixTasksProvider = Provider.family<List<Task>, EisenhowerQuadrant>((ref, quadrant) {
  final tasks = ref.watch(taskListProvider).valueOrNull ?? [];
  return tasks.where((t) => t.effectiveQuadrant == quadrant && t.status != TaskStatus.completed).toList();
});

final uncategorizedMatrixTasksProvider = Provider<List<Task>>((ref) {
  final tasks = ref.watch(taskListProvider).valueOrNull ?? [];
  return tasks.where((t) => t.effectiveQuadrant == null && t.status != TaskStatus.completed).toList();
});
