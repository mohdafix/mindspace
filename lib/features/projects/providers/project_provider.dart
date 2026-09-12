import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';

final projectRepositoryProvider =
    Provider<ProjectRepository>((ref) => ProjectRepository());

/// Fetches all projects for the current user.
final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];
  final repo = ref.read(projectRepositoryProvider);
  return repo.getProjects(userId);
});