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
