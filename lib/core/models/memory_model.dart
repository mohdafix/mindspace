import 'package:cloud_firestore/cloud_firestore.dart';

enum MemoryCategory { project, person, company, information, preference, note, document }

extension MemoryCategoryExtension on MemoryCategory {
  String toFirestoreString() {
    return name;
  }
  
  static MemoryCategory fromFirestoreString(String str) {
    return MemoryCategory.values.firstWhere(
      (e) => e.name == str,
      orElse: () => MemoryCategory.note,
    );
  }
}

class Memory {
  final String id;
  final String title;
  final String? content;
  final MemoryCategory category;
  final String? projectId;
  final String? contactId;
  final String? companyId;
  final List<String> relatedTaskIds;
  final List<String> relatedMemoryIds;
  final List<String> tags;
  final String? source;
  final int importance; // 1-5, default 3
  final double confidence; // 0.0-1.0, AI confidence
  final DateTime? lastUsedAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool aiGenerated;

  const Memory({
    required this.id,
    required this.title,
    this.content,
    this.category = MemoryCategory.note,
    this.projectId,
    this.contactId,
    this.companyId,
    this.relatedTaskIds = const [],
    this.relatedMemoryIds = const [],
    this.tags = const [],
    this.source,
    this.importance = 3,
    this.confidence = 1.0,
    this.lastUsedAt,
    required this.createdAt,
    this.updatedAt,
    this.aiGenerated = false,
  });

  Memory copyWith({
    String? id,
    String? title,
    String? content,
    MemoryCategory? category,
    String? projectId,
    String? contactId,
    String? companyId,
    List<String>? relatedTaskIds,
    List<String>? relatedMemoryIds,
    List<String>? tags,
    String? source,
    int? importance,
    double? confidence,
    DateTime? lastUsedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? aiGenerated,
  }) {
    return Memory(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      projectId: projectId ?? this.projectId,
      contactId: contactId ?? this.contactId,
      companyId: companyId ?? this.companyId,
      relatedTaskIds: relatedTaskIds ?? this.relatedTaskIds,
      relatedMemoryIds: relatedMemoryIds ?? this.relatedMemoryIds,
      tags: tags ?? this.tags,
      source: source ?? this.source,
      importance: importance ?? this.importance,
      confidence: confidence ?? this.confidence,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      aiGenerated: aiGenerated ?? this.aiGenerated,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      if (content != null) 'content': content,
      'category': category.toFirestoreString(),
      if (projectId != null) 'project_id': projectId,
      if (contactId != null) 'contact_id': contactId,
      if (companyId != null) 'company_id': companyId,
      'related_task_ids': relatedTaskIds,
      'related_memory_ids': relatedMemoryIds,
      'tags': tags,
      if (source != null) 'source': source,
      'importance': importance,
      'confidence': confidence,
      if (lastUsedAt != null) 'last_used_at': Timestamp.fromDate(lastUsedAt!),
      'created_at': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updated_at': Timestamp.fromDate(updatedAt!),
      'ai_generated': aiGenerated,
    };
  }

  factory Memory.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Memory(
      id: documentId,
      title: data['title'] as String? ?? '',
      content: data['content'] as String?,
      category: data['category'] != null 
          ? MemoryCategoryExtension.fromFirestoreString(data['category'] as String) 
          : MemoryCategory.note,
      projectId: data['project_id'] as String?,
      contactId: data['contact_id'] as String?,
      companyId: data['company_id'] as String?,
      relatedTaskIds: List<String>.from(data['related_task_ids'] ?? []),
      relatedMemoryIds: List<String>.from(data['related_memory_ids'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      source: data['source'] as String?,
      importance: data['importance'] as int? ?? 3,
      confidence: (data['confidence'] as num?)?.toDouble() ?? 1.0,
      lastUsedAt: (data['last_used_at'] as Timestamp?)?.toDate(),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
      aiGenerated: data['ai_generated'] as bool? ?? false,
    );
  }

  factory Memory.fromDocument(DocumentSnapshot doc) {
    return Memory.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
