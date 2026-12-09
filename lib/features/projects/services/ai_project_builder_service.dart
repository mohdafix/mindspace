import 'dart:convert';
import 'package:mindspace/core/assistant/ai_engine.dart';
import 'package:mindspace/core/models/ai_session_model.dart';
import 'package:mindspace/core/models/project_model.dart';
import 'package:mindspace/core/models/tracker_model.dart';
import 'package:mindspace/core/models/tracker_entry_model.dart';
import 'package:mindspace/features/projects/repositories/ai_session_repository.dart';
import 'package:mindspace/features/projects/repositories/project_repository.dart';
import 'package:mindspace/features/projects/repositories/project_flow_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_repository.dart';
import 'package:mindspace/features/projects/repositories/tracker_entry_repository.dart';
import 'package:mindspace/features/projects/services/ai_builder_prompts.dart';

/// Orchestrates the full AI Project Builder flow:
/// Document Upload → Extraction → Interview → Proposal → Build Project
class AiProjectBuilderService {
  final AiEngine _aiEngine;
  final AiSessionRepository _sessionRepo;
  final ProjectRepository _projectRepo;
  final ProjectFlowRepository _flowRepo;
  final TrackerRepository _trackerRepo;
  final TrackerEntryRepository _entryRepo;

  AiProjectBuilderService({
    required AiEngine aiEngine,
    required AiSessionRepository sessionRepo,
    required ProjectRepository projectRepo,
    required ProjectFlowRepository flowRepo,
    required TrackerRepository trackerRepo,
    required TrackerEntryRepository entryRepo,
  })  : _aiEngine = aiEngine,
        _sessionRepo = sessionRepo,
        _projectRepo = projectRepo,
        _flowRepo = flowRepo,
        _trackerRepo = trackerRepo,
        _entryRepo = entryRepo;

  // ──────────────────────────────────────────────────────────────────────────
  // Step 1: Extract document information
  // ──────────────────────────────────────────────────────────────────────────

  /// Creates an AiSession and extracts structured information from document text.
  /// Returns the session with extraction results populated.
  Future<AiSession> extractDocument({
    required String userId,
    required String projectId,
    required String documentText,
    String? documentUrl,
    String? documentType,
  }) async {
    // Create a new session in 'extracting' state
    final now = DateTime.now();
    final session = AiSession(
      id: '',
      status: 'extracting',
      documentUrl: documentUrl,
      documentType: documentType,
      createdAt: now,
    );
    AiSession created = await _sessionRepo.createSession(userId, projectId, session);

    // Call AI to extract
    final prompt = AiBuilderPrompts.extractionPrompt(documentText);
    final rawResponse = await _callAi(prompt);
    final extraction = _parseJson(rawResponse) as Map<String, dynamic>? ?? {};

    // Update session with extraction results
    final updated = created.copyWith(
      status: 'interviewing',
      extraction: extraction,
    );
    await _sessionRepo.updateSession(userId, projectId, updated);
    return updated;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Step 2: Get the next interview question
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns the next interview question, or null if the interview is complete.
  Future<Map<String, dynamic>?> getNextQuestion(AiSession session) async {
    final extraction = session.extraction;
    final answeredSoFar = session.interviewLog
        .where((e) => e.answer != null)
        .map((e) => {'question': e.question, 'answer': e.answer, 'topic': e.questionType})
        .toList();

    // Determine what is still missing
    final missing = _getMissingFields(extraction, session.interviewLog);
    if (missing.isEmpty) return null;

    final prompt = AiBuilderPrompts.nextQuestionPrompt(
      extraction: extraction,
      answeredSoFar: answeredSoFar,
      stillMissing: missing,
    );
    final rawResponse = await _callAi(prompt);
    if (rawResponse.trim().toLowerCase() == 'null') return null;
    return _parseJson(rawResponse) as Map<String, dynamic>?;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Step 3: Submit an interview answer
  // ──────────────────────────────────────────────────────────────────────────

  /// Records the user's answer to an interview question. Returns updated session.
  Future<AiSession> submitAnswer({
    required String userId,
    required String projectId,
    required AiSession session,
    required String question,
    required String questionType,
    required String answer,
  }) async {
    final now = DateTime.now();
    final newEntry = InterviewEntry(
      question: question,
      questionType: questionType,
      answer: answer,
      confidence: 'user_told_me',
      answeredAt: now,
    );
    final updated = session.copyWith(
      interviewLog: [...session.interviewLog, newEntry],
    );
    await _sessionRepo.updateSession(userId, projectId, updated);
    return updated;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Step 4: Generate the project proposal
  // ──────────────────────────────────────────────────────────────────────────

  /// Generates the full project structure proposal from extraction + decisions.
  /// Returns the session with status='proposing' and proposal populated.
  Future<AiSession> generateProposal({
    required String userId,
    required String projectId,
    required AiSession session,
  }) async {
    final decisions = session.interviewLog
        .where((e) => e.answer != null)
        .map((e) => {
              'topic': e.questionType,
              'decision': e.answer,
              'reasoning': 'User provided during interview',
            })
        .toList();

    final prompt = AiBuilderPrompts.proposalPrompt(
      extraction: session.extraction,
      decisions: decisions,
    );
    final rawResponse = await _callAi(prompt);
    final proposal = _parseJson(rawResponse) as Map<String, dynamic>? ?? {};

    final updated = session.copyWith(
      status: 'proposing',
      proposal: proposal,
    );
    await _sessionRepo.updateSession(userId, projectId, updated);
    return updated;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Step 5: Build the project from confirmed proposal
  // ──────────────────────────────────────────────────────────────────────────

  /// Writes Project + Flow + Trackers + Entries to Firestore.
  /// Returns the created Project.
  Future<Project> buildProject({
    required String userId,
    required AiSession session,
  }) async {
    final proposal = session.proposal;
    if (proposal == null) throw Exception('No proposal to build from');

    final fields = proposal['project_fields'] as Map<String, dynamic>? ?? {};
    final flowStagesData = (proposal['flow_stages'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final trackersData = (proposal['trackers'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    // Parse dates safely
    DateTime? startDate = _parseDate(fields['start_date'] as String?);
    DateTime? endDate = _parseDate(fields['end_date'] as String?);

    // 1. Create the project
    final project = await _projectRepo.createProject(
      userId,
      fields['name'] as String? ?? 'Untitled Project',
      description: fields['description'] as String?,
      client: fields['client'] as String?,
      contractValue: (fields['contract_value'] as num?)?.toDouble(),
      startDate: startDate,
      endDate: endDate,
      aiBuilt: true,
      sourceDocumentUrl: session.documentUrl,
    );

    // 2. Create flow stages (custom or default)
    if (flowStagesData.isNotEmpty) {
      await _flowRepo.createCustomFlow(userId, project.id, flowStagesData);
    } else {
      await _flowRepo.createDefaultFlow(userId, project.id);
    }

    // 3. Create trackers and their entries
    int trackerOrder = 1;
    for (final trackerData in trackersData) {
      final format = trackerData['format'] as String? ?? 'checklist';
      final statusOptions = (trackerData['status_options'] as List?)?.cast<String>() ??
          ['Not Started', 'In Progress', 'Done'];
      final columnsData = (trackerData['columns'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final entriesData = (trackerData['entries'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      final now = DateTime.now();
      final tracker = Tracker(
        id: '',
        name: trackerData['name'] as String? ?? 'Tracker',
        format: format,
        order: trackerOrder++,
        statusOptions: statusOptions,
        columns: columnsData.map((c) => TrackerColumn.fromMap(c)).toList(),
        aiReasoning: trackerData['ai_reasoning'] as String?,
        createdAt: now,
        updatedAt: now,
      );
      final createdTracker = await _trackerRepo.createTracker(userId, project.id, tracker);

      // Create entries
      int entryOrder = 1;
      for (final entryData in entriesData) {
        final entryNow = DateTime.now();
        await _entryRepo.createEntry(
          userId,
          project.id,
          createdTracker.id,
          TrackerEntry(
            id: '',
            order: entryOrder++,
            label: entryData['label'] as String? ?? '',
            isDone: format == 'checklist' ? false : null,
            status: (format == 'status_list' || format == 'progress_list')
                ? (statusOptions.isNotEmpty ? statusOptions.first : null)
                : null,
            createdAt: entryNow,
            updatedAt: entryNow,
          ),
        );
      }
    }

    // 4. Mark session as confirmed
    final updatedSession = session.copyWith(
      status: 'confirmed',
      confirmedAt: DateTime.now(),
    );
    await _sessionRepo.updateSession(userId, project.id, updatedSession);

    return project;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────────────────────────────────

  Future<String> _callAi(String prompt) async {
    final response = await _aiEngine.process(AiEngineRequest(
      systemPrompt: 'You are an AI assistant.',
      userMessage: prompt,
    ));
    if (response is AiTextResponse) {
      return response.text;
    }
    return '';
  }

  dynamic _parseJson(String raw) {
    try {
      // Strip markdown code fences if present
      String cleaned = raw.trim();
      if (cleaned.startsWith('```')) {
        cleaned = cleaned
            .replaceFirst(RegExp(r'^```[a-z]*\n?'), '')
            .replaceAll(RegExp(r'\n?```$'), '')
            .trim();
      }
      return jsonDecode(cleaned);
    } catch (_) {
      return null;
    }
  }

  List<String> _getMissingFields(
    Map<String, dynamic> extraction,
    List<InterviewEntry> log,
  ) {
    final alreadyAsked = log.map((e) => e.questionType).toSet();
    final missing = <String>[];

    // Core fields that are important to clarify
    const coreFields = [
      'project_name',
      'client',
      'contract_value',
      'start_date',
      'scope_summary',
    ];

    for (final field in coreFields) {
      if (alreadyAsked.contains(field)) continue;
      final entry = extraction[field] as Map?;
      if (entry == null) {
        missing.add(field);
        continue;
      }
      final confidence = entry['confidence'] as String?;
      final value = entry['value'];
      if (confidence == 'not_found' || value == null) {
        missing.add(field);
      }
    }
    return missing;
  }

  DateTime? _parseDate(String? raw) {
    if (raw == null || raw == 'null' || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }
}
