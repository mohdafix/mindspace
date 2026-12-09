import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/assistant/assistant_input.dart';
import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/assistant/context_engine.dart';
import 'package:mindspace/core/assistant/orchestrator.dart';
import 'package:mindspace/core/assistant/tools/tool_registry.dart';
import 'package:mindspace/core/assistant/tools/create_task_tool.dart';
import 'package:mindspace/core/assistant/tools/search_tasks_tool.dart';
import 'package:mindspace/core/assistant/tools/show_daily_overview_tool.dart';
import 'package:mindspace/core/assistant/tools/get_pipeline_tool.dart';
import 'package:mindspace/core/assistant/tools/get_waiting_on_tool.dart';
import 'package:mindspace/core/assistant/tools/get_schedule_tool.dart';
import 'package:mindspace/core/assistant/tools/update_task_tool.dart';
import 'package:mindspace/core/assistant/tools/create_list_tool.dart';
import 'package:mindspace/core/assistant/tools/update_list_tool.dart';
import 'package:mindspace/core/assistant/briefing_engine.dart';
import 'package:mindspace/core/assistant/workspace_composer.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';
import 'package:mindspace/features/mind/providers/mind_provider.dart';
import 'package:mindspace/core/assistant/tools/save_memory_tool.dart';
import 'package:mindspace/core/assistant/tools/search_memories_tool.dart';
import 'package:mindspace/features/projects/providers/project_provider.dart';
import 'package:mindspace/core/assistant/tools/create_project_tool.dart';
import 'package:mindspace/core/assistant/tools/get_project_status_tool.dart';
import 'package:mindspace/core/assistant/tools/update_tracker_entry_tool.dart';
import 'package:mindspace/core/assistant/tools/render_financial_projection_tool.dart';
import 'package:mindspace/core/assistant/tools/render_area_takeoff_tool.dart';

// ---------------------------------------------------------------------------
// AI Engine
// ---------------------------------------------------------------------------

/// Provides the [AiEngine] used exclusively by the assistant orchestrator.
///
/// WARNING: The API key is read from SharedPreferences for LOCAL DEVELOPMENT
/// ONLY. Production builds must route through a secure backend so the API key
/// never ships inside the Flutter application.
final aiEngineProvider = Provider<AiEngine>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final model = prefs.getString('openai_model') ?? 'gpt-4o-mini';

  // Use the secure Firebase backend implementation!
  return FirebaseAiEngine(model: model);
});

// ---------------------------------------------------------------------------
// Tool Registry
// ---------------------------------------------------------------------------

/// Registers all assistant tools that wrap existing domain repositories.
final toolRegistryProvider = Provider<ToolRegistry>((ref) {
  final taskRepo = ref.read(taskRepositoryProvider);
  final mindRepo = ref.read(mindRepositoryProvider);
  final projectRepo = ref.read(projectRepositoryProvider);
  final trackerRepo = ref.read(trackerRepositoryProvider);
  final sessionRepo = ref.read(aiSessionRepositoryProvider);
  final entryRepo = ref.read(trackerEntryRepositoryProvider);

  final registry = ToolRegistry();
  registry.register(CreateProjectTool(projectRepo));
  registry.register(GetProjectStatusTool(
      projectRepo: projectRepo, trackerRepo: trackerRepo));
  registry.register(UpdateTrackerEntryTool(
      sessionRepo: sessionRepo, entryRepo: entryRepo));
  registry.register(CreateTaskTool(taskRepo));
  registry.register(SearchTasksTool(taskRepo));
  registry.register(GetTodayTool(taskRepo));
  registry.register(ShowDailyOverviewTool());
  registry.register(GetPipelineTool(taskRepo));
  registry.register(GetWaitingOnTool(taskRepo));
  registry.register(GetScheduleTool(taskRepo));
  registry.register(UpdateTaskTool(taskRepo));
  registry.register(CreateListTool(ref));
  registry.register(UpdateListTool(ref));
  registry.register(SaveMemoryTool(mindRepo));
  registry.register(SearchMemoriesTool(mindRepo));
  registry.register(RenderFinancialProjectionTool());
  registry.register(RenderAreaTakeoffTool());
  return registry;
});

// ---------------------------------------------------------------------------
// Context Engine
// ---------------------------------------------------------------------------

final contextEngineProvider = Provider<ContextEngine>((ref) {
  return ContextEngine(ref);
});

// ---------------------------------------------------------------------------
// Orchestrator
// ---------------------------------------------------------------------------

final workspaceComposerProvider = Provider<WorkspaceComposer>((ref) {
  return WorkspaceComposer();
});

final assistantOrchestratorProvider = Provider<AssistantOrchestrator>((ref) {
  return AssistantOrchestrator(
    engine: ref.read(aiEngineProvider),
    contextEngine: ref.read(contextEngineProvider),
    toolRegistry: ref.read(toolRegistryProvider),
    composer: ref.read(workspaceComposerProvider),
  );
});

// ---------------------------------------------------------------------------
// Assistant UI State
// ---------------------------------------------------------------------------

/// A message in the assistant sequence
abstract class AssistantMessage {
  const AssistantMessage();
}

class AssistantUserMessage extends AssistantMessage {
  final String text;
  const AssistantUserMessage(this.text);
}

class AssistantBotMessage extends AssistantMessage {
  final AssistantResponse response;
  const AssistantBotMessage(this.response);
}

/// The state of the assistant interaction on the home screen.
class AssistantUiState {
  final bool isProcessing;
  final List<AssistantMessage> messages;
  final String? error;
  final List<Map<String, String>> history;

  const AssistantUiState({
    this.isProcessing = false,
    this.messages = const [],
    this.error,
    this.history = const [],
  });

  AssistantUiState copyWith({
    bool? isProcessing,
    List<AssistantMessage>? messages,
    String? error,
    List<Map<String, String>>? history,
  }) {
    return AssistantUiState(
      isProcessing: isProcessing ?? this.isProcessing,
      messages: messages ?? this.messages,
      error: error,
      history: history ?? this.history,
    );
  }
}

/// Notifier that manages the assistant interaction lifecycle.
class AssistantNotifier extends StateNotifier<AssistantUiState> {
  final Ref _ref;

  AssistantNotifier(this._ref) : super(const AssistantUiState());
  
  /// Send user input to the assistant and update state.
  Future<void> send(AssistantInput input) async {
    if (input.text.trim().isEmpty && input.attachments.isEmpty) return;

    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) {
      state = state.copyWith(error: 'Not signed in.');
      return;
    }

    final newHistory = [
      ...state.history,
      {'role': 'user', 'content': input.text}, // Just store text for history, don't store base64 in conversation history
    ];

    state = state.copyWith(
      isProcessing: true, 
      error: null,
      messages: [...state.messages, AssistantUserMessage(input.text)],
    );

    try {
      final orchestrator = _ref.read(assistantOrchestratorProvider);
      final response = await orchestrator.handle(userId, input, state.history);

      final updatedHistory = [
        ...newHistory,
        {'role': 'assistant', 'content': response.message},
      ];

      state = AssistantUiState(
        isProcessing: false,
        messages: [...state.messages, AssistantBotMessage(response)],
        history: updatedHistory,
      );

      // Invalidate task list so the UI reflects any changes made by tools
      _ref.invalidate(taskListProvider);
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        error: 'Something went wrong: $e',
      );
    }
  }

  /// Clear the last response.
  void clear() {
    state = const AssistantUiState();
  }
}

final assistantStateProvider =
    StateNotifierProvider<AssistantNotifier, AssistantUiState>((ref) {
  return AssistantNotifier(ref);
});

// ---------------------------------------------------------------------------
// Briefing
// ---------------------------------------------------------------------------

final briefingEngineProvider = Provider<BriefingEngine>((ref) {
  return BriefingEngine(
    aiEngine: ref.watch(aiEngineProvider),
    contextEngine: ref.watch(contextEngineProvider),
  );
});

final dailyBriefingProvider = FutureProvider.autoDispose<String>((ref) async {
  final engine = ref.watch(briefingEngineProvider);
  return engine.generateBriefing();
});
