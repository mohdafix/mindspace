import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/models/project_flow_model.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/core/models/tracker_entry_model.dart';
import 'package:mindspace/core/models/pending_change_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';
import 'package:mindspace/features/projects/repositories/project_flow_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_entry_repository.dart';
import 'package:mindspace/features/projects/repositories/ai_session_repository.dart';
import 'package:mindspace/features/projects/services/ai_project_builder_service.dart';
import 'package:mindspace/core/assistant/assistant_provider.dart';
// ---------------------------------------------------------------------------
// Repository Providers
// ---------------------------------------------------------------------------

final projectRepositoryProvider =
    Provider<ProjectRepository>((ref) => ProjectRepository());

final projectFlowRepositoryProvider =
    Provider<ProjectFlowRepository>((ref) => ProjectFlowRepository());

final trackerRepositoryProvider =
    Provider<TrackerRepository>((ref) => TrackerRepository());

final trackerEntryRepositoryProvider =
    Provider<TrackerEntryRepository>((ref) => TrackerEntryRepository());

final aiSessionRepositoryProvider =
    Provider<AiSessionRepository>((ref) => AiSessionRepository());

final aiProjectBuilderServiceProvider = Provider<AiProjectBuilderService>((ref) {
  return AiProjectBuilderService(
    aiEngine: ref.read(aiEngineProvider),
    sessionRepo: ref.read(aiSessionRepositoryProvider),
    projectRepo: ref.read(projectRepositoryProvider),
    flowRepo: ref.read(projectFlowRepositoryProvider),
    trackerRepo: ref.read(trackerRepositoryProvider),
    entryRepo: ref.read(trackerEntryRepositoryProvider),
  );
});

// ---------------------------------------------------------------------------
// Project Providers
// ---------------------------------------------------------------------------

/// Fetches all projects for the current user.
final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];
  final repo = ref.read(projectRepositoryProvider);
  return repo.getProjects(userId);
});

// ---------------------------------------------------------------------------
// Project Flow Providers
// ---------------------------------------------------------------------------

/// Fetches all flow stages for a specific project, sorted by order.
final projectFlowProvider =
    FutureProvider.family<List<ProjectFlowStage>, String>(
  (ref, projectId) async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return [];
    final repo = ref.read(projectFlowRepositoryProvider);
    return repo.getFlowStages(userId, projectId);
  },
);

// ---------------------------------------------------------------------------
// Tracker Providers
// ---------------------------------------------------------------------------

/// Fetches all trackers for a specific project, sorted by order.
final trackersProvider =
    FutureProvider.family<List<Tracker>, String>(
  (ref, projectId) async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return [];
    final repo = ref.read(trackerRepositoryProvider);
    return repo.getTrackers(userId, projectId);
  },
);

// ---------------------------------------------------------------------------
// Tracker Entry Providers
// ---------------------------------------------------------------------------

/// Parameter record for identifying entries: (projectId, trackerId).
typedef TrackerEntriesParam = (String, String);

/// Fetches all entries for a specific tracker, sorted by order.
final trackerEntriesProvider =
    FutureProvider.family<List<TrackerEntry>, TrackerEntriesParam>(
  (ref, param) async {
    final (projectId, trackerId) = param;
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return [];
    final repo = ref.read(trackerEntryRepositoryProvider);
    return repo.getEntries(userId, projectId, trackerId);
  },
);

// ---------------------------------------------------------------------------
// Pending Changes Providers
// ---------------------------------------------------------------------------

/// Fetches all PENDING (unresolved) AI changes for a specific project.
final pendingChangesProvider =
    FutureProvider.family<List<PendingChange>, String>(
  (ref, projectId) async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return [];
    final repo = ref.read(aiSessionRepositoryProvider);
    return repo.getPendingChanges(userId, projectId);
  },
);