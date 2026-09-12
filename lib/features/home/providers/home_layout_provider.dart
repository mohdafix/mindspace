import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/home/models/home_section.dart';
import 'package:mindspace/features/home/repositories/home_layout_repository.dart';

final homeLayoutRepositoryProvider =
    Provider<HomeLayoutRepository>((ref) => HomeLayoutRepository());

/// Resolves a stored order, dropping unknown names, de-duplicating, and
/// appending any missing sections (so new sections always appear).
List<HomeSection> resolveSectionOrder(List<String> saved) {
  final order = <HomeSection>[];
  for (final name in saved) {
    for (final section in HomeSection.values) {
      if (section.name == name && !order.contains(section)) {
        order.add(section);
      }
    }
  }
  for (final section in HomeSection.defaultOrder) {
    if (!order.contains(section)) order.add(section);
  }
  return order;
}

/// Loads the user's home section order (falls back to default).
final homeSectionOrderProvider = FutureProvider<List<HomeSection>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return HomeSection.defaultOrder;
  final saved = await ref.read(homeLayoutRepositoryProvider).getSectionOrder(userId);
  return resolveSectionOrder(saved);
});

/// Saves a new home section order and refreshes the dashboard.
class HomeLayoutController {
  final Ref _ref;

  HomeLayoutController(this._ref);

  Future<void> saveOrder(List<HomeSection> order) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) return;
    await _ref
        .read(homeLayoutRepositoryProvider)
        .setSectionOrder(userId, order.map((s) => s.name).toList());
    _ref.invalidate(homeSectionOrderProvider);
  }
}

final homeLayoutControllerProvider =
    Provider<HomeLayoutController>((ref) => HomeLayoutController(ref));