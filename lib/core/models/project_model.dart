import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  final String id;
  final String name;
  final String? description;
  final String status; // 'active', 'completed', 'archived'
  final int colorValue;
  final List<String> contactIds;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Project({
    required this.id,
    required this.name,
    this.description,
    this.status = 'active',
    required this.colorValue,
    this.contactIds = const [],
    this.tags = const [],
    required this.createdAt,
    this.updatedAt,
  });

  Color get color => Color(colorValue);

  Project copyWith({
    String? id,
    String? name,
    String? description,
    String? status,
    int? colorValue,
    List<String>? contactIds,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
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
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      if (description != null) 'description': description,
      'status': status,
      'color_value': colorValue,
      'contact_ids': contactIds,
      'tags': tags,
      'created_at': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updated_at': Timestamp.fromDate(updatedAt!),
    };
  }

  factory Project.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Project(
      id: documentId,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      status: data['status'] as String? ?? 'active',
      colorValue: data['color_value'] as int? ?? 0xFF9D4EDD,
      contactIds: List<String>.from(data['contact_ids'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }

  factory Project.fromDocument(DocumentSnapshot doc) {
    return Project.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
