import 'package:cloud_firestore/cloud_firestore.dart';

/// A proposed AI change to existing project data, awaiting user confirmation.
/// NEVER auto-expires — resolved only by 'user_accepted' or 'user_rejected'.
class PendingChange {
  final String id;

  /// 'pending' | 'accepted' | 'rejected'
  final String status;

  /// 'conversation' | 'document'
  final String source;

  final String description;

  /// 'tracker_entry' | 'flow' | 'project_field'
  final String targetType;

  final String? trackerId;
  final String? entryId;

  final Map<String, dynamic> proposedChanges;
  final Map<String, dynamic> previousValues;

  /// 'document_confirmed' | 'ai_inference' | 'user_told_me' | 'ai_proposed'
  final String confidence;

  final String aiReasoning;

  final DateTime createdAt;
  final DateTime? resolvedAt;

  /// 'user_accepted' | 'user_rejected'
  final String? resolvedBy;

  const PendingChange({
    required this.id,
    required this.status,
    required this.source,
    required this.description,
    required this.targetType,
    this.trackerId,
    this.entryId,
    required this.proposedChanges,
    required this.previousValues,
    required this.confidence,
    required this.aiReasoning,
    required this.createdAt,
    this.resolvedAt,
    this.resolvedBy,
  });

  bool get isPending => status == 'pending';

  PendingChange copyWith({
    String? id,
    String? status,
    String? source,
    String? description,
    String? targetType,
    String? trackerId,
    String? entryId,
    Map<String, dynamic>? proposedChanges,
    Map<String, dynamic>? previousValues,
    String? confidence,
    String? aiReasoning,
    DateTime? createdAt,
    DateTime? resolvedAt,
    String? resolvedBy,
  }) {
    return PendingChange(
      id: id ?? this.id,
      status: status ?? this.status,
      source: source ?? this.source,
      description: description ?? this.description,
      targetType: targetType ?? this.targetType,
      trackerId: trackerId ?? this.trackerId,
      entryId: entryId ?? this.entryId,
      proposedChanges: proposedChanges ?? this.proposedChanges,
      previousValues: previousValues ?? this.previousValues,
      confidence: confidence ?? this.confidence,
      aiReasoning: aiReasoning ?? this.aiReasoning,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'status': status,
      'source': source,
      'description': description,
      'target_type': targetType,
      if (trackerId != null) 'tracker_id': trackerId,
      if (entryId != null) 'entry_id': entryId,
      'proposed_changes': proposedChanges,
      'previous_values': previousValues,
      'confidence': confidence,
      'ai_reasoning': aiReasoning,
      'created_at': Timestamp.fromDate(createdAt),
      if (resolvedAt != null) 'resolved_at': Timestamp.fromDate(resolvedAt!),
      if (resolvedBy != null) 'resolved_by': resolvedBy,
    };
  }

  factory PendingChange.fromFirestore(Map<String, dynamic> data, String documentId) {
    return PendingChange(
      id: documentId,
      status: data['status'] as String? ?? 'pending',
      source: data['source'] as String? ?? 'conversation',
      description: data['description'] as String? ?? '',
      targetType: data['target_type'] as String? ?? 'tracker_entry',
      trackerId: data['tracker_id'] as String?,
      entryId: data['entry_id'] as String?,
      proposedChanges: Map<String, dynamic>.from(data['proposed_changes'] as Map? ?? {}),
      previousValues: Map<String, dynamic>.from(data['previous_values'] as Map? ?? {}),
      confidence: data['confidence'] as String? ?? 'ai_proposed',
      aiReasoning: data['ai_reasoning'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolvedAt: (data['resolved_at'] as Timestamp?)?.toDate(),
      resolvedBy: data['resolved_by'] as String?,
    );
  }

  factory PendingChange.fromDocument(DocumentSnapshot doc) {
    return PendingChange.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
