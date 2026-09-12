import 'package:mindspace/core/models/ai_models.dart';

enum ChatRole { user, assistant }

extension ChatRoleExtension on ChatRole {
  String toFirestoreString() => switch (this) {
        ChatRole.user => 'user',
        ChatRole.assistant => 'assistant',
      };

  static ChatRole fromFirestoreString(String str) =>
      str == 'assistant' ? ChatRole.assistant : ChatRole.user;
}

/// A single message in the assistant chat. Assistant messages may carry
/// suggested tasks/memories (as JSON in `payload`) that the UI can offer to save.
class ChatMessage {
  final String id;
  final ChatRole role;
  final String content;
  final List<AiSuggestedTask> suggestedTasks;
  final List<AiSuggestedMemory> suggestedMemories;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.suggestedTasks = const [],
    this.suggestedMemories = const [],
    required this.createdAt,
  });

  bool get hasSuggestions =>
      suggestedTasks.isNotEmpty || suggestedMemories.isNotEmpty;

  Map<String, dynamic> toFirestore() {
    return {
      'role': role.toFirestoreString(),
      'content': content,
      if (suggestedTasks.isNotEmpty)
        'suggested_tasks': suggestedTasks.map((t) => t.toFirestore()).toList(),
      if (suggestedMemories.isNotEmpty)
        'suggested_memories':
            suggestedMemories.map((m) => m.toFirestore()).toList(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ChatMessage.fromFirestore(String id, Map<String, dynamic> data) {
    return ChatMessage(
      id: id,
      role: ChatRoleExtension.fromFirestoreString(data['role'] as String? ?? 'user'),
      content: data['content'] as String? ?? '',
      suggestedTasks: (data['suggested_tasks'] as List<dynamic>? ?? [])
          .map((e) => AiSuggestedTask.fromFirestore(e as Map<String, dynamic>))
          .toList(),
      suggestedMemories: (data['suggested_memories'] as List<dynamic>? ?? [])
          .map((e) => AiSuggestedMemory.fromFirestore(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.tryParse(data['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}