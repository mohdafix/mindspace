import 'package:cloud_firestore/cloud_firestore.dart';

class Contact {
  final String id;
  final String name;
  final String? company;
  final String? role;
  final String? notes;
  final String? phone;
  final String? email;
  final List<String> projectIds;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Contact({
    required this.id,
    required this.name,
    this.company,
    this.role,
    this.notes,
    this.phone,
    this.email,
    this.projectIds = const [],
    this.tags = const [],
    required this.createdAt,
    this.updatedAt,
  });

  Contact copyWith({
    String? id,
    String? name,
    String? company,
    String? role,
    String? notes,
    String? phone,
    String? email,
    List<String>? projectIds,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      company: company ?? this.company,
      role: role ?? this.role,
      notes: notes ?? this.notes,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      projectIds: projectIds ?? this.projectIds,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      if (company != null) 'company': company,
      if (role != null) 'role': role,
      if (notes != null) 'notes': notes,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      'project_ids': projectIds,
      'tags': tags,
      'created_at': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updated_at': Timestamp.fromDate(updatedAt!),
    };
  }

  factory Contact.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Contact(
      id: documentId,
      name: data['name'] as String? ?? '',
      company: data['company'] as String?,
      role: data['role'] as String?,
      notes: data['notes'] as String?,
      phone: data['phone'] as String?,
      email: data['email'] as String?,
      projectIds: List<String>.from(data['project_ids'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate(),
    );
  }

  factory Contact.fromDocument(DocumentSnapshot doc) {
    return Contact.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }
}
