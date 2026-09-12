import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'ai_service.dart';

/// Mock AI service for V0.1 development.
/// Returns sample/hardcoded results. No real AI calls.
class MockAiService implements AiService {
  @override
  Future<AiAnalysisResult> analyzeText(String input, {List<String>? contextHints, CapturePreset preset = CapturePreset.auto, bool concise = false, bool deep = false}) async {
    // Simulate brief delay
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (preset == CapturePreset.memory || preset == CapturePreset.note) {
      return AiAnalysisResult(
        suggestedTasks: [],
        suggestedMemories: [
          AiSuggestedMemory(
            title: 'Note: $input',
            content: input,
            suggestedCategory: preset == CapturePreset.note ? MemoryCategory.note : MemoryCategory.information,
            confidence: 0.85,
          ),
        ],
        primaryClassification: preset == CapturePreset.note ? AiClassification.note : AiClassification.memory,
      );
    }
    
    return AiAnalysisResult(
      suggestedTasks: [
        AiSuggestedTask(
          title: 'Follow up: $input',
          suggestedPriority: TaskPriority.medium,
          suggestedType: TaskType.followUp,
          confidence: 0.85,
        ),
      ],
      suggestedMemories: [],
      primaryClassification: AiClassification.task,
    );
  }

  @override
  Future<AiAnalysisResult> analyzeImage(String imageUrl, {List<String>? contextHints, CapturePreset preset = CapturePreset.auto, bool deep = false}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return AiAnalysisResult(
      suggestedTasks: [
        AiSuggestedTask(
          title: 'Review processed image',
          suggestedPriority: TaskPriority.low,
          suggestedType: TaskType.task,
          confidence: 0.90,
        ),
      ],
      suggestedMemories: [
        AiSuggestedMemory(
          title: 'Image Memory',
          content: 'Extracted details from image',
          suggestedCategory: MemoryCategory.information,
          confidence: 0.85,
        ),
      ],
      primaryClassification: AiClassification.memory,
    );
  }

  @override
  Future<AiAnalysisResult> followUp(String userMessage, {String? context, List<String>? contextHints}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return AiAnalysisResult(
      suggestedTasks: [
        AiSuggestedTask(
          title: 'Follow-up: $userMessage',
          suggestedPriority: TaskPriority.medium,
          suggestedType: TaskType.followUp,
          confidence: 0.8,
        ),
      ],
      suggestedMemories: [],
      primaryClassification: AiClassification.task,
    );
  }

  @override
  Future<AiChatResult> chat(
    String userMessage, {
    List<String>? contextHints,
    List<Map<String, String>>? history,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final relevant = (contextHints ?? const [])
        .where((h) =>
            h.toLowerCase().contains(userMessage.toLowerCase()) ||
            userMessage.toLowerCase().contains(h.split(':').first.toLowerCase()))
        .toList();

    final answer = relevant.isEmpty
        ? 'I don\'t have anything in your saved mind that directly answers "$userMessage" yet. '
            'Add it as a memory and I\'ll remember it next time.'
        : 'From your saved mind:\n${relevant.map((m) => '\u2022 $m').join('\n')}';

    return AiChatResult(
      answer: answer,
      suggestedTasks: [
        AiSuggestedTask(
          title: 'Follow up: $userMessage',
          suggestedPriority: TaskPriority.medium,
          suggestedType: TaskType.followUp,
          confidence: 0.8,
        ),
      ],
      suggestedMemories: [
        AiSuggestedMemory(
          title: 'Asked about: $userMessage',
          content: 'The user asked the assistant about: $userMessage',
          suggestedCategory: MemoryCategory.note,
          confidence: 0.6,
        ),
      ],
    );
  }

  @override
  Future<AiPlanningResult> planDay(PlanRequest request) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final blocks = <PlannedBlock>[];
    int i = 0;
    for (final dynamic t in request.tasks) {
      final title = (t is Map && t['title'] != null)
          ? t['title'].toString()
          : 'Task ${i + 1}';
      blocks.add(PlannedBlock(
        taskId: (t is Map && t['id'] != null) ? t['id'].toString() : null,
        title: title,
        priority: (t is Map && t['priority'] != null)
            ? TaskPriorityExtension.fromFirestoreString(t['priority'].toString())
            : TaskPriority.medium,
        order: i,
        rationale: 'Mock rationale ${i + 1}',
      ));
      i++;
    }
    return AiPlanningResult(
      plannedBlocks: blocks,
      observations: ['You have ${request.tasks.length} tasks to work through.'],
      suggestions: [
        request.mode == PlanMode.timeBlocked
            ? 'Here is your proposed time-blocked schedule.'
            : 'Here is an ordered priority list for today.'
      ],
      mode: request.mode,
    );
  }

  @override
  Future<AiPlanningResult> reviewDay(PlanRequest request) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final done = request.tasks.length ~/ 2;
    return AiPlanningResult(
      plannedBlocks: const [],
      observations: ['You completed $done of ${request.tasks.length} tasks today.'],
      suggestions: ['Focus on your highest-priority pending task tomorrow.'],
      mode: PlanMode.ordered,
    );
  }

  @override
  Future<String> generateSuggestion(String prompt, {List<String>? contextHints}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return 'Mock suggestion for: $prompt';
  }
}
