import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum ProjectStatus {
  active,
  onTrack,
  atRisk,
  delayed,
  onHold,
  completed,
  lost,
  archived;

  String toFirestoreString() {
    switch (this) {
      case ProjectStatus.active: return 'active';
      case ProjectStatus.onTrack: return 'on_track';
      case ProjectStatus.atRisk: return 'at_risk';
      case ProjectStatus.delayed: return 'delayed';
      case ProjectStatus.onHold: return 'on_hold';
      case ProjectStatus.completed: return 'completed';
      case ProjectStatus.lost: return 'lost';
      case ProjectStatus.archived: return 'archived';
    }
  }

  static ProjectStatus fromFirestoreString(String? str) {
    switch (str) {
      case 'on_track': return ProjectStatus.onTrack;
      case 'at_risk': return ProjectStatus.atRisk;
      case 'delayed': return ProjectStatus.delayed;
      case 'on_hold': return ProjectStatus.onHold;
      case 'completed': return ProjectStatus.completed;
      case 'lost': return ProjectStatus.lost;
      case 'archived': return ProjectStatus.archived;
      default: return ProjectStatus.active;
    }
  }

  String get displayName {
    switch (this) {
      case ProjectStatus.active: return 'Active';
      case ProjectStatus.onTrack: return 'On Track';
      case ProjectStatus.atRisk: return 'At Risk';
      case ProjectStatus.delayed: return 'Delayed';
      case ProjectStatus.onHold: return 'On Hold';
      case ProjectStatus.completed: return 'Completed';
      case ProjectStatus.lost: return 'Lost';
      case ProjectStatus.archived: return 'Archived';
    }
  }

  Color get color {
    switch (this) {
      case ProjectStatus.active: return const Color(0xFF9D4EDD);
      case ProjectStatus.onTrack: return const Color(0xFF4CAF50);
      case ProjectStatus.atRisk: return const Color(0xFFFF9800);
      case ProjectStatus.delayed: return const Color(0xFFF44336);
      case ProjectStatus.onHold: return const Color(0xFF9E9E9E);
      case ProjectStatus.completed: return const Color(0xFF2196F3);
      case ProjectStatus.lost: return const Color(0xFF607D8B);
      case ProjectStatus.archived: return const Color(0xFF424242);
    }
  }
}

class Project {
  final String id;
  final String name;
  final String? description;
  final ProjectStatus status;
  final int colorValue;
  final List<String> contactIds;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // New V1 fields
  final String? currentFlowStage;
  final String progressMode;      // 'tracker' | 'manual'
  final double progressValue;     // 0.0 – 100.0
  final String? client;
  final double? contractValue;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool aiBuilt;
  final String? sourceDocumentUrl;

  const Project({
    required this.id,
    required this.name,
    this.description,
    this.status = ProjectStatus.active,
    required this.colorValue,
    this.contactIds = const [],
    this.tags = const [],
    required this.createdAt,
    this.updatedAt,
    this.currentFlowStage,
    this.progressMode = 'tracker',
    this.progressValue = 0.0,
    this.client,
    this.contractValue,
    this.startDate,
    this.endDate,
    this.aiBuilt = false,
    this.sourceDocumentUrl,
  });

  Color get color => Color(colorValue);

  Project copyWith({
    String? id,
    String? name,
    String? description,
    ProjectStatus? status,
    int? colorValue,
    List<String>? contactIds,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? currentFlowStage,
    String? progressMode,
    double? progressValue,
    String? client,
    double? contractValue,
    DateTime? startDate,
    DateTime? endDate,
    bool? aiBuilt,
    String? sourceDocumentUrl,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      status: status ?? this.status,
      colorValue: colorValue ?? this.colorValue,
      contactIds: contactIds ?? this.contactIds,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      currentFlowStage: currentFlowStage ?? this.currentFlowStage,
      progressMode: progressMode ?? this.progressMode,
      progressValue: progressValue ?? this.progressValue,
      client: client ?? this.client,
      contractValue: contractValue ?? this.contractValue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      aiBuilt: aiBuilt ?? this.aiBuilt,
      sourceDocumentUrl: sourceDocumentUrl ?? this.sourceDocumentUrl,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      if (description != null) 'description': description,
      'status': status.toFirestoreString(),
      'color_value': colorValue,
      'contact_ids': contactIds,
      'tags': tags,
      'created_at': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updated_at': Timestamp.fromDate(updatedAt!),
      if (currentFlowStage != null) 'current_flow_stage': currentFlowStage,
      'progress_mode': progressMode,
      'progress_value': progressValue,
      if (client != null) 'client': client,
      if (contractValue != null) 'contract_value': contractValue,
      if (startDate != null) 'start_date': Timestamp.fromDate(startDate!),
      if (endDate != null) 'end_date': Timestamp.fromDate(endDate!),
      'ai_built': aiBuilt,
      if (sourceDocumentUrl != null) 'source_document_url': sourceDocumentUrl,
    };
  }

  factory Project.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Project(
      id: documentId,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      status: ProjectStatus.fromFirestoreString(data['status'] as String?),
      colorValue: data['color_value'] as int? ?? 0xFF9D4EDD,
      contactIds: List<String>.from(data['contact_ids'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
      currentFlowStage: data['current_flow_stage'] as String?,
      progressMode: data['progress_mode'] as String? ?? 'tracker',
      progressValue: (data['progress_value'] as num?)?.toDouble() ?? 0.0,
      client: data['client'] as String?,
      contractValue: (data['contract_value'] as num?)?.toDouble(),
      startDate: (data['start_date'] as Timestamp?)?.toDate(),
      endDate: (data['end_date'] as Timestamp?)?.toDate(),
      aiBuilt: data['ai_built'] as bool? ?? false,
      sourceDocumentUrl: data['source_document_url'] as String?,
    );
  }

  factory Project.fromDocument(DocumentSnapshot doc) {
    return Project.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
