import 'package:cloud_firestore/cloud_firestore.dart';

/// Column definition for a Table-format tracker.
class TrackerColumn {
  final String key;
  final String label;
  final String type; // 'text' | 'number' | 'boolean' | 'status'
  final int order;

  const TrackerColumn({
    required this.key,
    required this.label,
    required this.type,
    required this.order,
  });

  TrackerColumn copyWith({
    String? key,
    String? label,
    String? type,
    int? order,
  }) {
    return TrackerColumn(
      key: key ?? this.key,
      label: label ?? this.label,
      type: type ?? this.type,
      order: order ?? this.order,
    );
  }

  Map<String, dynamic> toMap() => {
    'key': key,
    'label': label,
    'type': type,
    'order': order,
  };

  factory TrackerColumn.fromMap(Map<String, dynamic> map) {
    return TrackerColumn(
      key: map['key'] as String? ?? '',
      label: map['label'] as String? ?? '',
      type: map['type'] as String? ?? 'text',
      order: map['order'] as int? ?? 0,
    );
  }
}

/// A Tracker is a named structured list belonging to a Project.
/// Format determines how entries are rendered and how completion is calculated.
class Tracker {
  final String id;
  final String name;
  final String? description;

  /// 'checklist' | 'status_list' | 'progress_list' | 'table' | 'custom'
  final String format;
  final int order;

  /// Column definitions — used by 'table' and 'custom' formats.
  final List<TrackerColumn> columns;

  /// Status options — used by 'status_list', 'progress_list', and table status columns.
  final List<String> statusOptions;

  /// Auto-calculated from entries. Range: 0.0–100.0.
  final double completionPercent;

  /// Reserved for V2 weighted progress. Default 1.0 (equal weight).
  final double weight;

  /// AI reasoning for this tracker's format recommendation.
  final String? aiReasoning;

  final DateTime createdAt;
  final DateTime updatedAt;

  const Tracker({
    required this.id,
    required this.name,
    this.description,
    required this.format,
    required this.order,
    this.columns = const [],
    this.statusOptions = const ['Not Started', 'In Progress', 'Done'],
    this.completionPercent = 0.0,
    this.weight = 1.0,
    this.aiReasoning,
    required this.createdAt,
    required this.updatedAt,
  });

  Tracker copyWith({
    String? id,
    String? name,
    String? description,
    String? format,
    int? order,
    List<TrackerColumn>? columns,
    List<String>? statusOptions,
    double? completionPercent,
    double? weight,
    String? aiReasoning,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Tracker(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      format: format ?? this.format,
      order: order ?? this.order,
      columns: columns ?? this.columns,
      statusOptions: statusOptions ?? this.statusOptions,
      completionPercent: completionPercent ?? this.completionPercent,
      weight: weight ?? this.weight,
      aiReasoning: aiReasoning ?? this.aiReasoning,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      if (description != null) 'description': description,
      'format': format,
      'order': order,
      'columns': columns.map((c) => c.toMap()).toList(),
      'status_options': statusOptions,
      'completion_percent': completionPercent,
      'weight': weight,
      if (aiReasoning != null) 'ai_reasoning': aiReasoning,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  factory Tracker.fromFirestore(Map<String, dynamic> data, String documentId) {
    final columnsList = data['columns'] as List<dynamic>? ?? [];
    return Tracker(
      id: documentId,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      format: data['format'] as String? ?? 'checklist',
      order: data['order'] as int? ?? 0,
      columns: columnsList
          .map((c) => TrackerColumn.fromMap(c as Map<String, dynamic>))
          .toList(),
      statusOptions: List<String>.from(data['status_options'] ?? ['Not Started', 'In Progress', 'Done']),
      completionPercent: (data['completion_percent'] as num?)?.toDouble() ?? 0.0,
      weight: (data['weight'] as num?)?.toDouble() ?? 1.0,
      aiReasoning: data['ai_reasoning'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory Tracker.fromDocument(DocumentSnapshot doc) {
    return Tracker.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
