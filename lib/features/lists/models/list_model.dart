import 'package:cloud_firestore/cloud_firestore.dart';

class ListItemModel {
  final String id;
  final String text;
  final bool isCompleted;
  final int order;

  const ListItemModel({
    required this.id,
    required this.text,
    this.isCompleted = false,
    this.order = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'isCompleted': isCompleted,
      'order': order,
    };
  }

  factory ListItemModel.fromMap(Map<String, dynamic> map) {
    return ListItemModel(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      isCompleted: map['isCompleted'] ?? false,
      order: map['order'] ?? 0,
    );
  }

  ListItemModel copyWith({
    String? id,
    String? text,
    bool? isCompleted,
    int? order,
  }) {
    return ListItemModel(
      id: id ?? this.id,
      text: text ?? this.text,
      isCompleted: isCompleted ?? this.isCompleted,
      order: order ?? this.order,
    );
  }
}

class ListModel {
  final String id;
  final String userId;
  final String title;
  final String? type; // e.g. grocery, packing, etc.
  final List<ListItemModel> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ListModel({
    required this.id,
    required this.userId,
    required this.title,
    this.type,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'type': type,
      'items': items.map((x) => x.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory ListModel.fromMap(Map<String, dynamic> map, String id) {
    return ListModel(
      id: id,
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      type: map['type'],
      items: List<ListItemModel>.from(
        (map['items'] as List<dynamic>? ?? []).map((x) => ListItemModel.fromMap(x)),
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  ListModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? type,
    List<ListItemModel>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ListModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      type: type ?? this.type,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
