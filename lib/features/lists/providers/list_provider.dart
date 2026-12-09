import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/lists/models/list_model.dart';
import 'package:mindspace/features/lists/repositories/list_repository.dart';

final listRepositoryProvider = Provider<ListRepository>((ref) {
  return ListRepository();
});

final listsProvider = StreamProvider<List<ListModel>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const Stream.empty();

  final repository = ref.watch(listRepositoryProvider);
  return repository.watchLists(userId);
});

final listProvider = StreamProvider.family<ListModel?, String>((ref, listId) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return const Stream.empty();

  final repository = ref.watch(listRepositoryProvider);
  return repository.watchList(userId, listId);
});
