import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mindspace/core/models/ai_models.dart';
import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/models/memory_model.dart';
import 'package:mindspace/core/services/ai_service.dart';

class OpenRouterService implements AiService {
  final String apiKey;
  final String model;

  /// Stronger model used when [AiService.analyzeText]\/[analyzeImage] is
  /// called with `deep: true` (for noisy or hard inputs).
  final String deepModel;

  /// Base URL for the OpenAI-compatible chat completions endpoint.
  /// OpenRouter mirrors the OpenAI API, so the same code path works for both.
  /// - OpenRouter: https://openrouter.ai/api/v1
  /// - OpenAI:     https://api.openai.com/v1
  final String baseUrl;

  OpenRouterService({
    required this.apiKey,
    this.model = 'google/gemini-2.5-flash:free', // Default free model on OpenRouter
    this.deepModel = 'openai/gpt-4o-mini',
    this.baseUrl = 'https://openrouter.ai/api/v1',
  });

  static const _persona = '''
You are the AI brain of "Mindspace", a personal assistant app used by a quantity surveyor (QS)
working in construction. The user frequently captures: client price requests, quotes, invoices,
product/material pricing and stock, site meeting notes, and follow-ups (often pasted from WhatsApp).
Domain shorthand you should understand: BOQ, NCR, RFI, variation order, claim, scope of work,
provisional sum, payment terms, and lead times.

Use this domain knowledge to extract better items while staying factual:
- a request to price/send a quote becomes a follow_up (or payment) task, with the client name and
  amount captured when present;
- pricing/material details with numbers are often a purchase task OR a memory that records the
  amount so it can be quoted later;
- anything not work-related (personal plans, health, family) is handled with the same general rules
  and priorities. You NEVER output false positives: only extract what the input actually says.
''';

  /// Due-date inference rules + final self-check, shared by every extractor.
  static const _sharedAnalysisRules = '''
DUE DATE RULES — set "due_date" only when a date or urgency is expressed:
- explicit date or day ("Friday", "by March 3", "next Monday") -> that exact date
- "asap", "urgent", "today", "before noon", "end of day" -> today
- "tomorrow", "by tomorrow" -> tomorrow
- otherwise leave "due_date" null. NEVER invent a date that is not implied.

FINAL CHECK before responding: re-read the user's input once more. Make sure you did not miss any
action items, names, amounts, or deadlines. If the same item appears twice, keep it only once.
Only output JSON.
''';

  static const _analysisSchema = '''
{
  "classification": "task" | "memory" | "note" | "ignore",
  "tasks": [
    {
      "title": "Clear action-oriented title",
      "description": "Optional details",
      "priority": "low" | "medium" | "high" | "urgent",
      "type": "task" | "follow_up" | "call" | "message" | "purchase" | "payment" | "appointment" | "personal" | "work",
      "due_date": "ISO8601 string or null if not specified",
      "project": "project/tag name the task belongs to, or null",
      "client_name": "name of the client/company/person involved, or null",
      "amount": "numeric amount if the input states one, or null",
      "confidence": "0.0 to 1.0",
      "reasoning": "one short sentence: why you chose this type/priority/due date"
    }
  ],
  "memories": [
    {
      "title": "Short title",
      "content": "The actual memory/information to remember",
      "category": "project" | "person" | "company" | "information" | "preference" | "note" | "document",
      "confidence": "0.0 to 1.0",
      "reasoning": "one short sentence: why this is worth remembering"
    }
  ]
}
''';

  /// Renders the user's saved mind context for a prompt, capped to keep
  /// requests fast and within token limits.
  String _contextBlock(List<String>? contextHints) {
    if (contextHints == null || contextHints.isEmpty) {
      return '(no saved mind context provided)';
    }
    var lines = contextHints.map((h) => '- $h').join('\n');
    if (lines.length > 7000) {
      lines = '${lines.substring(0, 7000)}\n... (truncated)';
    }
    return lines;
  }

  @override
  Future<AiAnalysisResult> analyzeText(String input, {List<String>? contextHints, CapturePreset preset = CapturePreset.auto, bool concise = false, bool deep = false}) async {
    final presetInstruction = _presetInstruction(preset);
    final brevityInstruction = concise
        ? 'Be CONCISE. Extract only the essential items; keep titles short and skip trivial details.'
        : '';
    final systemPrompt = '''
$_persona

You are analyzing the user's input and extracting any implied tasks or memories.
If the input relates to the user's already-saved mind context, use it to disambiguate
names, clients, and projects (do not treat the context as new input).
$presetInstruction
$brevityInstruction
$_sharedAnalysisRules

The user's saved mind context (memories & active tasks):
${_contextBlock(contextHints)}

Respond ONLY with a valid JSON object using this exact schema:
$_analysisSchema
''';

    try {
      final result = await _chat(systemPrompt, input, model: deep ? deepModel : null);
      return _parseAnalysisResponse(result);
    } catch (e) {
      throw Exception('Failed to analyze text: $e');
    }
  }

  String _presetInstruction(CapturePreset preset) {
    switch (preset) {
      case CapturePreset.auto:
        return 'Classify the input yourself into tasks and/or memories.';
      case CapturePreset.task:
        return 'The user indicated this is a TASK. Extract it as a task; do not output memories. Set "classification" to "task".';
      case CapturePreset.memory:
        return 'The user indicated this is a MEMORY/record. Extract it as a memory; do not output tasks. Set "classification" to "memory".';
      case CapturePreset.note:
        return 'The user indicated this is a NOTE. Extract it as a note memory; do not output tasks. Set "classification" to "note".';
    }
  }

  MemoryCategory _parseMemoryCategory(String? categoryStr) {
    switch (categoryStr) {
      case 'project': return MemoryCategory.project;
      case 'person': return MemoryCategory.person;
      case 'company': return MemoryCategory.company;
      case 'information': return MemoryCategory.information;
      case 'preference': return MemoryCategory.preference;
      case 'note': return MemoryCategory.note;
      case 'document': return MemoryCategory.document;
      default: return MemoryCategory.note;
    }
  }

  @override
  Future<AiAnalysisResult> analyzeImage(
    String imageUrl, {
    List<String>? contextHints,
    CapturePreset preset = CapturePreset.auto,
    bool deep = false,
  }) async {
    final presetInstruction = _presetInstruction(preset);
    final systemPrompt = '''
$_persona

You are analyzing an image (for example a screenshot of a conversation, a photo, or a document).
Read any text in the image carefully (OCR). Numbers next to items are often prices/amounts — capture
them into "amount" or into a memory so they can be quoted later. Extract any implied tasks, follow-ups,
and memories from its content. When you see action items, deadlines, requests, or commitments in the
image, turn them into tasks with due dates when specified. Recognize the user's saved mind context to
disambiguate names, clients, and projects.
$presetInstruction
$_sharedAnalysisRules

The user's saved mind context (memories & active tasks):
${_contextBlock(contextHints)}

Respond ONLY with a valid JSON object using this exact schema:
$_analysisSchema
''';

    try {
      final result = await _chatWithImage(systemPrompt, imageUrl, model: deep ? deepModel : null);
      return _parseAnalysisResponse(result);
    } catch (e) {
      throw Exception('Failed to analyze image: $e');
    }
  }

  @override
  Future<AiAnalysisResult> followUp(
    String userMessage, {
    String? context,
    List<String>? contextHints,
  }) async {
    final systemPrompt = '''
$_persona

You already extracted tasks and memories from the user's earlier input. The previous extraction was:
$context

The user is now asking a follow-up question to refine or extend that extraction.
Incorporate the user's request (e.g. "what did I miss?", "add reminders", "break that task into steps",
"tag this to X project") and respond ONLY with new tasks and/or memories. Do not repeat items already
present unless the user asks for an edited version of them.
$_sharedAnalysisRules
Respond ONLY with a valid JSON object using this exact schema:
$_analysisSchema
''';

    try {
      final result = await _chat(systemPrompt, userMessage);
      return _parseAnalysisResponse(result);
    } catch (e) {
      throw Exception('Failed follow-up: $e');
    }
  }

  @override
  Future<AiChatResult> chat(
    String userMessage, {
    List<String>? contextHints,
    List<Map<String, String>>? history,
  }) async {
    final memoryBlock = contextHints == null || contextHints.isEmpty
        ? '(no memories loaded yet)'
        : contextHints.map((m) => '- $m').join('\n');

    final systemPrompt = '''
$_persona

You are the assistant of "Mindspace", a personal task and memory app.
You have access to the user's saved mind: their memories, notes, preferences, tasks, and contacts.
Use this information to answer their question accurately and honestly, as if you know them.

If the information to answer is IN the mind context below, answer using it, and reference the item
you used (e.g. "From your memory: <title>"). If it is NOT in the context, say so clearly and
suggest what they could capture that would let you help next time. Keep answers concise and helpful.

The user's mind context:
$memoryBlock

You may also capture NEW follow-up tasks or memories that arise from answering the question.
Respond ONLY with a valid JSON object using this exact schema:
{
  "answer": "your plain-text answer to the user",
  "tasks": [
    {
      "title": "Clear action-oriented title",
      "description": "Optional details",
      "priority": "low" | "medium" | "high" | "urgent",
      "type": "task" | "follow_up" | "call" | "message" | "purchase" | "payment" | "appointment" | "personal" | "work",
      "due_date": "ISO8601 string or null if not specified",
      "project": "project/tag name the task belongs to, or null",
      "client_name": "client/company/person involved, or null",
      "amount": "numeric amount if the input states one, or null",
      "confidence": "0.0 to 1.0",
      "reasoning": "one short sentence"
    }
  ],
  "memories": [
    {
      "title": "Short title",
      "content": "The actual memory/information to remember",
      "category": "project" | "person" | "company" | "information" | "preference" | "note" | "document",
      "confidence": "0.0 to 1.0",
      "reasoning": "one short sentence"
    }
  ]
}
''';

    try {
      final result = await _chat(systemPrompt, userMessage, messages: history);
      return _parseChatResponse(result);
    } catch (e) {
      throw Exception('Failed chat: $e');
    }
  }

  /// Shared parser for analyzeText / analyzeImage / followUp responses.
  AiAnalysisResult _parseAnalysisResponse(Map<String, dynamic> result) {
    final classificationStr = result['classification'] as String? ?? 'ignore';
    final AiClassification classification = AiClassification.values.firstWhere(
      (e) => e.name == classificationStr,
      orElse: () => AiClassification.ignore,
    );

    final List<AiSuggestedTask> tasks = [];
    if (result['tasks'] != null) {
      for (final t in result['tasks']) {
        tasks.add(AiSuggestedTask(
          title: t['title'] ?? 'Untitled Task',
          description: t['description'],
          suggestedPriority: TaskPriorityExtension.fromFirestoreString(t['priority'] ?? 'medium'),
          suggestedType: TaskTypeExtension.fromFirestoreString(t['type'] ?? 'task'),
          suggestedDueDate: t['due_date'] != null ? DateTime.tryParse(t['due_date']) : null,
          suggestedProject: t['project'],
          suggestedClient: t['client_name'],
          suggestedAmount: t['amount'] != null ? (t['amount'] as num).toDouble() : null,
          reasoning: t['reasoning'],
          confidence: (t['confidence'] as num?)?.toDouble() ?? 0.9,
        ));
      }
    }

    final List<AiSuggestedMemory> memories = [];
    if (result['memories'] != null) {
      for (final m in result['memories']) {
        memories.add(AiSuggestedMemory(
          title: m['title'] ?? 'Untitled Memory',
          content: m['content'],
          suggestedCategory: _parseMemoryCategory(m['category']),
          reasoning: m['reasoning'],
          confidence: (m['confidence'] as num?)?.toDouble() ?? 0.9,
        ));
      }
    }

    return AiAnalysisResult(
      suggestedTasks: tasks,
      suggestedMemories: memories,
      primaryClassification: classification,
      rawResponse: result['__raw__'] as String?,
    );
  }

  /// Parses a chat response that contains an answer plus optional new items.
  AiChatResult _parseChatResponse(Map<String, dynamic> result) {
    final raw = result['__raw__'] as String?;
    result.remove('__raw__');

    final List<AiSuggestedTask> tasks = [];
    if (result['tasks'] != null) {
      for (final t in result['tasks']) {
        tasks.add(AiSuggestedTask(
          title: t['title'] ?? 'Untitled Task',
          description: t['description'],
          suggestedPriority: TaskPriorityExtension.fromFirestoreString(t['priority'] ?? 'medium'),
          suggestedType: TaskTypeExtension.fromFirestoreString(t['type'] ?? 'task'),
          suggestedDueDate: t['due_date'] != null ? DateTime.tryParse(t['due_date']) : null,
          suggestedProject: t['project'],
          suggestedClient: t['client_name'],
          suggestedAmount: t['amount'] != null ? (t['amount'] as num).toDouble() : null,
          reasoning: t['reasoning'],
          confidence: (t['confidence'] as num?)?.toDouble() ?? 0.9,
        ));
      }
    }

    final List<AiSuggestedMemory> memories = [];
    if (result['memories'] != null) {
      for (final m in result['memories']) {
        memories.add(AiSuggestedMemory(
          title: m['title'] ?? 'Untitled Memory',
          content: m['content'],
          suggestedCategory: _parseMemoryCategory(m['category']),
          reasoning: m['reasoning'],
          confidence: (m['confidence'] as num?)?.toDouble() ?? 0.9,
        ));
      }
    }

    return AiChatResult(
      answer: result['answer'] as String? ?? '',
      suggestedTasks: tasks,
      suggestedMemories: memories,
      rawResponse: raw,
    );
  }

  /// Chat completion where the user message includes an image (vision).
  /// Uses the OpenAI vision content-part format, which OpenRouter mirrors.
  Future<Map<String, dynamic>> _chatWithImage(String systemPrompt, String imageUrl, {String? model}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        if (baseUrl.contains('openrouter.ai')) 'HTTP-Referer': 'https://mindspace.app',
        if (baseUrl.contains('openrouter.ai')) 'X-Title': 'Mindspace',
      },
      body: jsonEncode({
        'model': model ?? this.model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {
            'role': 'user',
            'content': [
              {'type': 'text', 'text': 'Extract tasks and memories from this image.'},
              {'type': 'image_url', 'image_url': {'url': imageUrl}},
            ],
          },
        ],
        'response_format': {'type': 'json_object'},
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('AI API error: ${response.statusCode} - ${response.body}');
    }

    final data = jsonDecode(response.body);
    final content = data['choices'][0]['message']['content'] as String;

    String cleanContent = content.trim();
    if (cleanContent.startsWith('```json')) {
      cleanContent = cleanContent.substring(7);
    } else if (cleanContent.startsWith('```')) {
      cleanContent = cleanContent.substring(3);
    }
    if (cleanContent.endsWith('```')) {
      cleanContent = cleanContent.substring(0, cleanContent.length - 3);
    }
    cleanContent = cleanContent.trim();

    final Map<String, dynamic> result = jsonDecode(cleanContent);
    result['__raw__'] = content;
    return result;
  }

  @override
  Future<AiPlanningResult> planDay(PlanRequest request) async {
    final now = request.targetDate ?? DateTime.now();
    final isBlocked = request.mode == PlanMode.timeBlocked;

    final systemPrompt = '''
You are the AI planning assistant of "Mindspace", a personal task and memory app.
Today's date: ${now.toIso8601String()}

The user has the following active tasks. Plan their day by prioritising based on urgency,
importance, type, time estimates, and dependencies.

Tasks:
${_tasksBlock(request)}

${isBlocked ? 'Produce a time-blocked schedule. Assign each selected task a startTime and endTime within a reasonable working day, with short gaps where sensible.' : 'Produce an ordered priority list. Do not invent start/end times.'}

Respond ONLY with valid JSON using this exact schema:
{
  "blocks": [
    {
      "task_id": "original task id, or null",
      "title": "task title",
      "priority": "low|medium|high|urgent",
      "type": "task|follow_up|call|message|purchase|payment|appointment|personal|work",
      "start_time": "ISO8601 or null (only for time-blocked mode)",
      "end_time": "ISO8601 or null (only for time-blocked mode)",
      "order": 0,
      "rationale": "short reason why this is placed here"
    }
  ],
  "observations": ["noticeable pattern, risk, or imbalance in the day"],
  "suggestions": ["actionable tip to make the day go better"]
}
''';

    return _parsePlanningResponse(
      await _chat(systemPrompt, 'Generate my plan for today.'),
      mode: request.mode,
    );
  }

  /// End-of-day review: summarize progress and pre-seed tomorrow's priorities.
  @override
  Future<AiPlanningResult> reviewDay(PlanRequest request) async {
    final now = request.targetDate ?? DateTime.now();

    final systemPrompt = '''
You are the end-of-day review assistant of "Mindspace", a personal task and memory app.
Today's date: ${now.toIso8601String()}

The user's current tasks (with statuses) are:
${_tasksBlock(request)}

Produce a concise end-of-day review:
- observations: how the day went (e.g. completed a lot of urgent work, several tasks overdue,
  a blocked task is still waiting). Max 3.
- suggestions: what to focus on tomorrow and how to improve. Max 3.
- blocks: the most important tasks to carry into tomorrow, in priority order (no times).

Respond ONLY with valid JSON using this exact schema:
{
  "blocks": [
    {
      "task_id": "original task id, or null",
      "title": "task title",
      "priority": "low|medium|high|urgent",
      "type": "task|follow_up|call|message|purchase|payment|appointment|personal|work",
      "start_time": null,
      "end_time": null,
      "order": 0,
      "rationale": "why this carries to tomorrow"
    }
  ],
  "observations": ["summary of today's progress"],
  "suggestions": ["what to focus on tomorrow"]
}
''';

    return _parsePlanningResponse(
      await _chat(systemPrompt, 'Review my day.'),
      mode: PlanMode.ordered,
    );
  }

  /// Shared prompt segment listing tasks and optional memory context.
  String _tasksBlock(PlanRequest request) {
    final StringBuffer buffer = StringBuffer();
    for (final dynamic t in request.tasks) {
      buffer.writeln(_taskToLine(t));
    }
    if (request.includeMemories && request.contextHints != null) {
      buffer.writeln('Context:');
      for (final m in request.contextHints!) {
        buffer.writeln('- $m');
      }
    }
    return buffer.toString().isEmpty ? '(no tasks)' : buffer.toString();
  }

  /// Performs a chat completion and returns the parsed JSON map result.
  /// [messages] optionally prepends prior conversation turns as `{role, content}`.
  /// [model] overrides the default model (used for "deep" analysis).
  Future<Map<String, dynamic>> _chat(
    String systemPrompt,
    String userPrompt, {
    List<Map<String, String>>? messages,
    String? model,
  }) async {
    final prior = (messages ?? const [])
        .map((m) => {'role': m['role'] ?? 'user', 'content': m['content'] ?? ''})
        .toList();

    final response = await http.post(
      Uri.parse('$baseUrl/chat/completions'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        if (baseUrl.contains('openrouter.ai')) 'HTTP-Referer': 'https://mindspace.app',
        if (baseUrl.contains('openrouter.ai')) 'X-Title': 'Mindspace',
      },
      body: jsonEncode({
        'model': model ?? this.model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          ...prior,
          {'role': 'user', 'content': userPrompt},
        ],
        'response_format': {'type': 'json_object'},
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('AI API error: ${response.statusCode} - ${response.body}');
    }

    final data = jsonDecode(response.body);
    final content = data['choices'][0]['message']['content'] as String;

    String cleanContent = content.trim();
    if (cleanContent.startsWith('```json')) {
      cleanContent = cleanContent.substring(7);
    } else if (cleanContent.startsWith('```')) {
      cleanContent = cleanContent.substring(3);
    }
    if (cleanContent.endsWith('```')) {
      cleanContent = cleanContent.substring(0, cleanContent.length - 3);
    }
    cleanContent = cleanContent.trim();

    final Map<String, dynamic> result = jsonDecode(cleanContent);
    result['__raw__'] = content;
    return result;
  }

  /// Parses blocks/observations/suggestions from a raw chat JSON map.
  AiPlanningResult _parsePlanningResponse(
    Map<String, dynamic> result, {
    required PlanMode mode,
  }) {
    final raw = result['__raw__'] as String?;
    result.remove('__raw__');

    final List<PlannedBlock> blocks = [];
    if (result['blocks'] != null) {
      int idx = 0;
      for (final b in (result['blocks'] as List<dynamic>)) {
        final bMap = b as Map<String, dynamic>;
        DateTime? start = bMap['start_time'] != null ? DateTime.tryParse(bMap['start_time'] as String) : null;
        DateTime? end = bMap['end_time'] != null ? DateTime.tryParse(bMap['end_time'] as String) : null;
        blocks.add(PlannedBlock(
          taskId: bMap['task_id'] as String?,
          title: bMap['title'] as String? ?? 'Untitled',
          priority: TaskPriorityExtension.fromFirestoreString(bMap['priority'] ?? 'medium'),
          type: TaskTypeExtension.fromFirestoreString(bMap['type'] ?? 'task'),
          startTime: start,
          endTime: end,
          order: bMap['order'] as int? ?? idx,
          rationale: bMap['rationale'] as String?,
          confidence: 0.9,
        ));
        idx++;
      }
    }

    return AiPlanningResult(
      plannedBlocks: blocks,
      observations: List<String>.from(result['observations'] ?? []),
      suggestions: List<String>.from(result['suggestions'] ?? []),
      mode: mode,
      rawResponse: raw,
    );
  }

  String _taskToLine(dynamic t) {
    if (t is Task) {
      final due = t.dueDate != null ? t.dueDate!.toIso8601String() : 'none';
      return '- [id=${t.id}] ${t.title} '
          '(priority=${t.priority.name}, type=${t.type.name}, status=${t.status.name}, '
          'due=$due, est=${t.estimatedMinutes ?? 0}min, tags=${t.tags.isEmpty ? 'none' : t.tags.join(',')})';
    }
    if (t is Map<String, dynamic>) {
      final due = t['dueDate'] ?? t['due_date'] ?? 'none';
      return '- [id=${t['id'] ?? '?'}] ${t['title'] ?? 'Untitled'} '
          '(priority=${t['priority'] ?? 'medium'}, type=${t['type'] ?? 'task'}, due=$due)';
    }
    return '- $t';
  }

  @override
  Future<String> generateSuggestion(String prompt, {List<String>? contextHints}) {
    throw UnimplementedError();
  }
}
