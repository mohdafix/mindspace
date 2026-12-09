import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectFlowStage {
  final String id;
  final int order;
  final String label;
  final String status; // 'completed' | 'active' | 'pending'
  final DateTime? completedAt;
  final String? notes;
  final DateTime createdAt;

  const ProjectFlowStage({
    required this.id,
    required this.order,
    required this.label,
    this.status = 'pending',
    this.completedAt,
    this.notes,
    required this.createdAt,
  });

  bool get isCompleted => status == 'completed';
  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';

  ProjectFlowStage copyWith({
    String? id,
    int? order,
    String? label,
    String? status,
    DateTime? completedAt,
    String? notes,
    DateTime? createdAt,
  }) {
    return ProjectFlowStage(
      id: id ?? this.id,
      order: order ?? this.order,
      label: label ?? this.label,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'order': order,
      'label': label,
      'status': status,
      if (completedAt != null) 'completed_at': Timestamp.fromDate(completedAt!),
      if (notes != null) 'notes': notes,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  factory ProjectFlowStage.fromFirestore(Map<String, dynamic> data, String documentId) {
    return ProjectFlowStage(
      id: documentId,
      order: data['order'] as int? ?? 0,
      label: data['label'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      completedAt: (data['completed_at'] as Timestamp?)?.toDate(),
      notes: data['notes'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory ProjectFlowStage.fromDocument(DocumentSnapshot doc) {
    return ProjectFlowStage.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }

  /// The default 6-stage project flow applied to all new projects.
  static List<Map<String, dynamic>> get defaultFlowFirestore {
    const stages = [
      'Quotation',
      'Award Decision',
      'Awarded',
      'Start Work',
      'Completed',
      'Closed',
    ];
    final now = Timestamp.fromDate(DateTime.now());
    return List.generate(stages.length, (i) => {
      'order': i + 1,
      'label': stages[i],
      'status': 'pending',
      'created_at': now,
    });
  }
}
