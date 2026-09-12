import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/mind/repositories/mind_repository.dart';

final mindRepositoryProvider = Provider<MindRepository>((ref) => MindRepository());

final memoriesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];
  final repo = ref.read(mindRepositoryProvider);
  return repo.getMemories(userId);
});
