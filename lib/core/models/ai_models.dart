import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/models/memory_model.dart';

enum AiClassification { task, memory, event, note, document, ignore }

class AiSuggestedTask {
  final String title;
  final String? description;
  final TaskPriority suggestedPriority;
  final TaskType suggestedType;
  final DateTime? suggestedDueDate;
  final String? suggestedProject;
  final String? suggestedContact;
  final String? suggestedClient;
  final double? suggestedAmount;
  final String? reasoning;
  final double confidence;
  bool selected;

  AiSuggestedTask({
    required this.title,
    this.description,
    this.suggestedPriority = TaskPriority.medium,
    this.suggestedType = TaskType.task,
    this.suggestedDueDate,
    this.suggestedProject,
    this.suggestedContact,
    this.suggestedClient,
    this.suggestedAmount,
    this.reasoning,
    required this.confidence,
    this.selected = true,
  });

  AiSuggestedTask copyWith({
    String? title,
    String? description,
    TaskPriority? suggestedPriority,
    TaskType? suggestedType,
    DateTime? suggestedDueDate,
    String? suggestedProject,
    String? suggestedContact,
    String? suggestedClient,
    double? suggestedAmount,
    String? reasoning,
    double? confidence,
    bool? selected,
  }) {
    return AiSuggestedTask(
      title: title ?? this.title,
      description: description ?? this.description,
      suggestedPriority: suggestedPriority ?? this.suggestedPriority,
      suggestedType: suggestedType ?? this.suggestedType,
      suggestedDueDate: suggestedDueDate ?? this.suggestedDueDate,
      suggestedProject: suggestedProject ?? this.suggestedProject,
      suggestedContact: suggestedContact ?? this.suggestedContact,
      suggestedClient: suggestedClient ?? this.suggestedClient,
      suggestedAmount: suggestedAmount ?? this.suggestedAmount,
      reasoning: reasoning ?? this.reasoning,
      confidence: confidence ?? this.confidence,
      selected: selected ?? this.selected,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      if (description != null) 'description': description,
      'suggested_priority': suggestedPriority.toFirestoreString(),
      'suggested_type': suggestedType.toFirestoreString(),
      if (suggestedDueDate != null) 'suggested_due_date': suggestedDueDate!.toIso8601String(),
      if (suggestedProject != null) 'suggested_project': suggestedProject,
      if (suggestedContact != null) 'suggested_contact': suggestedContact,
      if (suggestedClient != null) 'suggested_client': suggestedClient,
      if (suggestedAmount != null) 'suggested_amount': suggestedAmount,
      if (reasoning != null) 'reasoning': reasoning,
      'confidence': confidence,
      'selected': selected,
    };
  }

  factory AiSuggestedTask.fromFirestore(Map<String, dynamic> data) {
    return AiSuggestedTask(
      title: data['title'] as String? ?? '',
      description: data['description'] as String?,
      suggestedPriority: data['suggested_priority'] != null
          ? TaskPriorityExtension.fromFirestoreString(data['suggested_priority'] as String)
          : TaskPriority.medium,
      suggestedType: data['suggested_type'] != null
          ? TaskTypeExtension.fromFirestoreString(data['suggested_type'] as String)
          : TaskType.task,
      suggestedDueDate: data['suggested_due_date'] != null
          ? DateTime.tryParse(data['suggested_due_date'] as String)
          : null,
      suggestedProject: data['suggested_project'] as String?,
      suggestedContact: data['suggested_contact'] as String?,
      suggestedClient: data['suggested_client'] as String?,
      suggestedAmount: (data['suggested_amount'] as num?)?.toDouble(),
      reasoning: data['reasoning'] as String?,
      confidence: (data['confidence'] as num?)?.toDouble() ?? 1.0,
      selected: data['selected'] as bool? ?? true,
    );
  }
}

class AiSuggestedMemory {
  final String title;
  final String? content;
  final MemoryCategory suggestedCategory;
  final String? reasoning;
  final double confidence;
  bool selected;

  AiSuggestedMemory({
    required this.title,
    this.content,
    this.suggestedCategory = MemoryCategory.note,
    this.reasoning,
    required this.confidence,
    this.selected = true,
  });

  AiSuggestedMemory copyWith({
    String? title,
    String? content,
    MemoryCategory? suggestedCategory,
    String? reasoning,
    double? confidence,
    bool? selected,
  }) {
    return AiSuggestedMemory(
      title: title ?? this.title,
      content: content ?? this.content,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      reasoning: reasoning ?? this.reasoning,
      confidence: confidence ?? this.confidence,
      selected: selected ?? this.selected,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      if (content != null) 'content': content,
      'suggested_category': suggestedCategory.toFirestoreString(),
      if (reasoning != null) 'reasoning': reasoning,
      'confidence': confidence,
      'selected': selected,
    };
  }

  factory AiSuggestedMemory.fromFirestore(Map<String, dynamic> data) {
    return AiSuggestedMemory(
      title: data['title'] as String? ?? '',
      content: data['content'] as String?,
      suggestedCategory: data['suggested_category'] != null
          ? MemoryCategoryExtension.fromFirestoreString(data['suggested_category'] as String)
          : MemoryCategory.note,
      reasoning: data['reasoning'] as String?,
      confidence: (data['confidence'] as num?)?.toDouble() ?? 1.0,
      selected: data['selected'] as bool? ?? true,
    );
  }
}

class AiAnalysisResult {
  final List<AiSuggestedTask> suggestedTasks;
  final List<AiSuggestedMemory> suggestedMemories;
  final String? suggestedProject;
  final AiClassification primaryClassification;
  final String? rawResponse;

  const AiAnalysisResult({
    this.suggestedTasks = const [],
    this.suggestedMemories = const [],
    this.suggestedProject,
    this.primaryClassification = AiClassification.ignore,
    this.rawResponse,
  });

  AiAnalysisResult copyWith({
    List<AiSuggestedTask>? suggestedTasks,
    List<AiSuggestedMemory>? suggestedMemories,
    String? suggestedProject,
    AiClassification? primaryClassification,
    String? rawResponse,
  }) {
    return AiAnalysisResult(
      suggestedTasks: suggestedTasks ?? this.suggestedTasks,
      suggestedMemories: suggestedMemories ?? this.suggestedMemories,
      suggestedProject: suggestedProject ?? this.suggestedProject,
      primaryClassification: primaryClassification ?? this.primaryClassification,
      rawResponse: rawResponse ?? this.rawResponse,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'suggested_tasks': suggestedTasks.map((e) => e.toFirestore()).toList(),
      'suggested_memories': suggestedMemories.map((e) => e.toFirestore()).toList(),
      if (suggestedProject != null) 'suggested_project': suggestedProject,
      'primary_classification': primaryClassification.name,
      if (rawResponse != null) 'raw_response': rawResponse,
    };
  }

  factory AiAnalysisResult.fromFirestore(Map<String, dynamic> data) {
    return AiAnalysisResult(
      suggestedTasks: (data['suggested_tasks'] as List<dynamic>? ?? [])
          .map((e) => AiSuggestedTask.fromFirestore(e as Map<String, dynamic>))
          .toList(),
      suggestedMemories: (data['suggested_memories'] as List<dynamic>? ?? [])
          .map((e) => AiSuggestedMemory.fromFirestore(e as Map<String, dynamic>))
          .toList(),
      suggestedProject: data['suggested_project'] as String?,
      primaryClassification: AiClassification.values.firstWhere(
        (e) => e.name == data['primary_classification'],
        orElse: () => AiClassification.ignore,
      ),
      rawResponse: data['raw_response'] as String?,
    );
  }
}

enum PlanMode { ordered, timeBlocked }

class PlannedBlock {
  final String? taskId;
  final String title;
  final TaskPriority priority;
  final TaskType type;
  final DateTime? startTime;
  final DateTime? endTime;
  final int order;
  final String? rationale;
  final double confidence;
  bool selected;

  PlannedBlock({
    this.taskId,
    required this.title,
    this.priority = TaskPriority.medium,
    this.type = TaskType.task,
    this.startTime,
    this.endTime,
    required this.order,
    this.rationale,
    this.confidence = 0.9,
    this.selected = true,
  });

  PlannedBlock copyWith({
    String? taskId,
    String? title,
    TaskPriority? priority,
    TaskType? type,
    DateTime? startTime,
    DateTime? endTime,
    int? order,
    String? rationale,
    double? confidence,
    bool? selected,
  }) {
    return PlannedBlock(
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      priority: priority ?? this.priority,
      type: type ?? this.type,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      order: order ?? this.order,
      rationale: rationale ?? this.rationale,
      confidence: confidence ?? this.confidence,
      selected: selected ?? this.selected,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      if (taskId != null) 'task_id': taskId,
      'title': title,
      'priority': priority.toFirestoreString(),
      'type': type.toFirestoreString(),
      if (startTime != null) 'start_time': startTime!.toIso8601String(),
      if (endTime != null) 'end_time': endTime!.toIso8601String(),
      'order': order,
      if (rationale != null) 'rationale': rationale,
      'confidence': confidence,
      'selected': selected,
    };
  }

  factory PlannedBlock.fromFirestore(Map<String, dynamic> data) {
    return PlannedBlock(
      taskId: data['task_id'] as String?,
      title: data['title'] as String? ?? '',
      priority: data['priority'] != null
          ? TaskPriorityExtension.fromFirestoreString(data['priority'] as String)
          : TaskPriority.medium,
      type: data['type'] != null
          ? TaskTypeExtension.fromFirestoreString(data['type'] as String)
          : TaskType.task,
      startTime: data['start_time'] != null ? DateTime.tryParse(data['start_time'] as String) : null,
      endTime: data['end_time'] != null ? DateTime.tryParse(data['end_time'] as String) : null,
      order: data['order'] as int? ?? 0,
      rationale: data['rationale'] as String?,
      confidence: (data['confidence'] as num?)?.toDouble() ?? 0.9,
      selected: data['selected'] as bool? ?? true,
    );
  }
}

/// Result of a memory-aware chat turn: the assistant's plain-text answer plus
/// any suggested new tasks/memories that should be offered for saving.
class AiChatResult {
  final String answer;
  final List<AiSuggestedTask> suggestedTasks;
  final List<AiSuggestedMemory> suggestedMemories;
  final String? rawResponse;

  const AiChatResult({
    this.answer = '',
    this.suggestedTasks = const [],
    this.suggestedMemories = const [],
    this.rawResponse,
  });

  AiChatResult copyWith({
    String? answer,
    List<AiSuggestedTask>? suggestedTasks,
    List<AiSuggestedMemory>? suggestedMemories,
    String? rawResponse,
  }) {
    return AiChatResult(
      answer: answer ?? this.answer,
      suggestedTasks: suggestedTasks ?? this.suggestedTasks,
      suggestedMemories: suggestedMemories ?? this.suggestedMemories,
      rawResponse: rawResponse ?? this.rawResponse,
    );
  }
}

class AiPlanningResult {
  final List<Task> plannedTasks;
  final List<PlannedBlock> plannedBlocks;
  final List<String> observations;
  final List<String> suggestions;
  final PlanMode mode;
  final String? rawResponse;

  const AiPlanningResult({
    this.plannedTasks = const [],
    this.plannedBlocks = const [],
    this.observations = const [],
    this.suggestions = const [],
    this.mode = PlanMode.ordered,
    this.rawResponse,
  });

  AiPlanningResult copyWith({
    List<Task>? plannedTasks,
    List<PlannedBlock>? plannedBlocks,
    List<String>? observations,
    List<String>? suggestions,
    PlanMode? mode,
    String? rawResponse,
  }) {
    return AiPlanningResult(
      plannedTasks: plannedTasks ?? this.plannedTasks,
      plannedBlocks: plannedBlocks ?? this.plannedBlocks,
      observations: observations ?? this.observations,
      suggestions: suggestions ?? this.suggestions,
      mode: mode ?? this.mode,
      rawResponse: rawResponse ?? this.rawResponse,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'planned_tasks': plannedTasks.map((e) => e.toFirestore()).toList(),
      'planned_blocks': plannedBlocks.map((e) => e.toFirestore()).toList(),
      'observations': observations,
      'suggestions': suggestions,
      'mode': mode.name,
      if (rawResponse != null) 'raw_response': rawResponse,
    };
  }

  factory AiPlanningResult.fromFirestore(Map<String, dynamic> data) {
    return AiPlanningResult(
      plannedTasks: (data['planned_tasks'] as List<dynamic>? ?? [])
          .map((e) => Task.fromFirestore(e as Map<String, dynamic>, e['id'] as String? ?? ''))
          .toList(),
      plannedBlocks: (data['planned_blocks'] as List<dynamic>? ?? [])
          .map((e) => PlannedBlock.fromFirestore(e as Map<String, dynamic>))
          .toList(),
      observations: List<String>.from(data['observations'] ?? []),
      suggestions: List<String>.from(data['suggestions'] ?? []),
      mode: PlanMode.values.firstWhere(
        (e) => e.name == data['mode'],
        orElse: () => PlanMode.ordered,
      ),
      rawResponse: data['raw_response'] as String?,
    );
  }
}
