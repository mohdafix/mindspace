import 'package:cloud_firestore/cloud_firestore.dart';

class InterviewEntry {
  final String question;
  final String questionType;
  final String? answer;
  final String? confidence;
  final DateTime? answeredAt;

  const InterviewEntry({
    required this.question,
    required this.questionType,
    this.answer,
    this.confidence,
    this.answeredAt,
  });

  Map<String, dynamic> toMap() => {
    'question': question,
    'question_type': questionType,
    if (answer != null) 'answer': answer,
    if (confidence != null) 'confidence': confidence,
    if (answeredAt != null) 'answered_at': Timestamp.fromDate(answeredAt!),
  };

  factory InterviewEntry.fromMap(Map<String, dynamic> map) {
    return InterviewEntry(
      question: map['question'] as String? ?? '',
      questionType: map['question_type'] as String? ?? '',
      answer: map['answer'] as String?,
      confidence: map['confidence'] as String?,
      answeredAt: (map['answered_at'] as Timestamp?)?.toDate(),
    );
  }
}

class AiDecision {
  final String topic;
  final String decision;
  final String reasoning;

  const AiDecision({
    required this.topic,
    required this.decision,
    required this.reasoning,
  });

  Map<String, dynamic> toMap() => {
    'topic': topic,
    'decision': decision,
    'reasoning': reasoning,
  };

  factory AiDecision.fromMap(Map<String, dynamic> map) {
    return AiDecision(
      topic: map['topic'] as String? ?? '',
      decision: map['decision'] as String? ?? '',
      reasoning: map['reasoning'] as String? ?? '',
    );
  }
}

/// Tracks the state of one AI Project Builder run.
class AiSession {
  final String id;

  /// 'extracting' | 'interviewing' | 'proposing' | 'confirmed' | 'cancelled'
  final String status;

  final String? documentUrl;

  /// 'bq' | 'tender' | 'po' | 'contract' | 'quotation' | 'drawing' | 'excel' | 'other'
  final String? documentType;

  /// Raw extraction results. Each field has value + confidence.
  final Map<String, dynamic> extraction;

  final List<InterviewEntry> interviewLog;
  final List<AiDecision> decisions;

  /// The proposed project structure — populated during 'proposing' state.
  final Map<String, dynamic>? proposal;

  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? cancelledAt;

  const AiSession({
    required this.id,
    required this.status,
    this.documentUrl,
    this.documentType,
    this.extraction = const {},
    this.interviewLog = const [],
    this.decisions = const [],
    this.proposal,
    required this.createdAt,
    this.confirmedAt,
    this.cancelledAt,
  });

  AiSession copyWith({
    String? id,
    String? status,
    String? documentUrl,
    String? documentType,
    Map<String, dynamic>? extraction,
    List<InterviewEntry>? interviewLog,
    List<AiDecision>? decisions,
    Map<String, dynamic>? proposal,
    DateTime? createdAt,
    DateTime? confirmedAt,
    DateTime? cancelledAt,
  }) {
    return AiSession(
      id: id ?? this.id,
      status: status ?? this.status,
      documentUrl: documentUrl ?? this.documentUrl,
      documentType: documentType ?? this.documentType,
      extraction: extraction ?? this.extraction,
      interviewLog: interviewLog ?? this.interviewLog,
      decisions: decisions ?? this.decisions,
      proposal: proposal ?? this.proposal,
      createdAt: createdAt ?? this.createdAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'status': status,
      if (documentUrl != null) 'document_url': documentUrl,
      if (documentType != null) 'document_type': documentType,
      'extraction': extraction,
      'interview_log': interviewLog.map((e) => e.toMap()).toList(),
      'decisions': decisions.map((d) => d.toMap()).toList(),
      if (proposal != null) 'proposal': proposal,
      'created_at': Timestamp.fromDate(createdAt),
      if (confirmedAt != null) 'confirmed_at': Timestamp.fromDate(confirmedAt!),
      if (cancelledAt != null) 'cancelled_at': Timestamp.fromDate(cancelledAt!),
    };
  }

  factory AiSession.fromFirestore(Map<String, dynamic> data, String documentId) {
    final logList = data['interview_log'] as List<dynamic>? ?? [];
    final decisionList = data['decisions'] as List<dynamic>? ?? [];
    return AiSession(
      id: documentId,
      status: data['status'] as String? ?? 'extracting',
      documentUrl: data['document_url'] as String?,
      documentType: data['document_type'] as String?,
      extraction: Map<String, dynamic>.from(data['extraction'] as Map? ?? {}),
      interviewLog: logList.map((e) => InterviewEntry.fromMap(e as Map<String, dynamic>)).toList(),
      decisions: decisionList.map((d) => AiDecision.fromMap(d as Map<String, dynamic>)).toList(),
      proposal: data['proposal'] != null ? Map<String, dynamic>.from(data['proposal']) : null,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      confirmedAt: (data['confirmed_at'] as Timestamp?)?.toDate(),
      cancelledAt: (data['cancelled_at'] as Timestamp?)?.toDate(),
    );
  }

  factory AiSession.fromDocument(DocumentSnapshot doc) {
    return AiSession.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
