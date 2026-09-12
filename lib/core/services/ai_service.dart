import 'package:mindspace/core/models/ai_models.dart';

/// Optional destination preset the user can select *before* analysis.
/// Selecting one avoids the model having to re-classify the input, saving
/// tokens (faster + cheaper). Defaults to [CapturePreset.auto].
enum CapturePreset { auto, task, memory, note }

/// Options controlling how much context and structure the daily planner uses.
/// Toggling sources off reduces tokens sent to the model (faster + cheaper).
class PlanRequest {
  final List<dynamic> tasks;
  final PlanMode mode;
  final bool includeMemories;
  final bool includeProjects;
  final bool includePreferences;
  final List<String>? contextHints;
  final DateTime? targetDate;

  const PlanRequest({
    required this.tasks,
    this.mode = PlanMode.ordered,
    this.includeMemories = true,
    this.includeProjects = false,
    this.includePreferences = false,
    this.contextHints,
    this.targetDate,
  });
}

/// Abstract AI service interface.
/// Implement this for each AI provider (Groq, Gemini, OpenAI, etc.).
/// Keep API keys and secrets OUT of the Flutter client.
abstract class AiService {
  /// Analyze text input and extract tasks, memories, and classifications.
  /// [deep] uses a stronger model for harder/noisier inputs.
  Future<AiAnalysisResult> analyzeText(
    String input, {
    List<String>? contextHints,
    CapturePreset preset = CapturePreset.auto,
    bool concise = false,
    bool deep = false,
  });

  /// Analyze an image (screenshot, photo) and extract information.
  /// [deep] uses a stronger model for harder/noisier inputs.
  Future<AiAnalysisResult> analyzeImage(
    String imageUrl, {
    List<String>? contextHints,
    CapturePreset preset = CapturePreset.auto,
    bool deep = false,
  });

  /// Follow-up refinement: ask the AI a question about the previous result
  /// (e.g. "what did I miss?", "add reminders"). Returns new/extracted items.
  Future<AiAnalysisResult> followUp(
    String userMessage, {
    String? context,
    List<String>? contextHints,
  });

  /// Memory-aware chat: answer the user's question grounded in their saved
  /// memories/tasks (passed via [contextHints]). Returns a plain-text answer
  /// plus any suggested tasks/memories that should be offered for saving.
  /// [history] carries prior turns as `{role, content}` maps for continuity.
  Future<AiChatResult> chat(
    String userMessage, {
    List<String>? contextHints,
    List<Map<String, String>>? history,
  });

  /// Generate a daily plan based on tasks, priorities, and context.
  Future<AiPlanningResult> planDay(PlanRequest request);

  /// Review how the day went: summarize progress and pre-seed tomorrow.
  Future<AiPlanningResult> reviewDay(PlanRequest request);

  /// Generate a suggestion or observation.
  Future<String> generateSuggestion(
    String prompt, {
    List<String>? contextHints,
  });
}
