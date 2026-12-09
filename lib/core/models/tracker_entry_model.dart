import 'package:cloud_firestore/cloud_firestore.dart';

/// One row/item inside a Tracker.
class TrackerEntry {
  final String id;
  final int order;
  final String label;

  // For: checklist
  final bool? isDone;

  // For: status_list and progress_list
  final String? status;

  // For: progress_list (optional finer control alongside status)
  final double? progressPercent;

  // For: table — key-value pairs matching tracker.columns
  final Map<String, dynamic> data;

  // Optional linkage to Tasks
  final List<String> linkedTaskIds;

  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TrackerEntry({
    required this.id,
    required this.order,
    required this.label,
    this.isDone,
    this.status,
    this.progressPercent,
    this.data = const {},
    this.linkedTaskIds = const [],
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  TrackerEntry copyWith({
    String? id,
    int? order,
    String? label,
    bool? isDone,
    String? status,
    double? progressPercent,
    Map<String, dynamic>? data,
    List<String>? linkedTaskIds,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TrackerEntry(
      id: id ?? this.id,
      order: order ?? this.order,
      label: label ?? this.label,
      isDone: isDone ?? this.isDone,
      status: status ?? this.status,
      progressPercent: progressPercent ?? this.progressPercent,
      data: data ?? this.data,
      linkedTaskIds: linkedTaskIds ?? this.linkedTaskIds,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'order': order,
      'label': label,
      if (isDone != null) 'is_done': isDone,
      if (status != null) 'status': status,
      if (progressPercent != null) 'progress_percent': progressPercent,
      if (data.isNotEmpty) 'data': data,
      'linked_task_ids': linkedTaskIds,
      if (notes != null) 'notes': notes,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  factory TrackerEntry.fromFirestore(Map<String, dynamic> data, String documentId) {
    return TrackerEntry(
      id: documentId,
      order: data['order'] as int? ?? 0,
      label: data['label'] as String? ?? '',
      isDone: data['is_done'] as bool?,
      status: data['status'] as String?,
      progressPercent: (data['progress_percent'] as num?)?.toDouble(),
      data: Map<String, dynamic>.from(data['data'] as Map? ?? {}),
      linkedTaskIds: List<String>.from(data['linked_task_ids'] ?? []),
      notes: data['notes'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory TrackerEntry.fromDocument(DocumentSnapshot doc) {
    return TrackerEntry.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
