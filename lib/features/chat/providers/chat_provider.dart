import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/capture/providers/capture_provider.dart';
import 'package:mindspace/features/capture/providers/mind_context_provider.dart';
import 'package:mindspace/features/chat/models/chat_message_model.dart';
import 'package:mindspace/features/chat/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository());

/// Streams the user's chat history from Firestore (oldest-first).
final chatMessagesProvider = StreamProvider<List<ChatMessage>>((ref) async* {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    yield const [];
    return;
  }
  yield* ref.read(chatRepositoryProvider).watchMessages(userId);
});

/// True while an assistant reply is in flight.
final chatSendingProvider = StateProvider<bool>((ref) => false);

final chatControllerProvider = Provider<ChatController>((ref) {
  return ChatController(ref: ref);
});

class ChatController {
  final Ref ref;

  ChatController({required this.ref});

  /// Sends the user's message, persists it, grounds the AI in the user's
  /// memories/tasks, and persists the assistant's reply.
  Future<void> send(String text, {bool roleplay = false}) async {
    final userId = ref.read(currentUserIdProvider);
    final message = text.trim();
    if (userId == null || message.isEmpty) return;

    if (ref.read(chatSendingProvider)) return;
    ref.read(chatSendingProvider.notifier).state = true;

    try {
      final repo = ref.read(chatRepositoryProvider);

      await repo.addMessage(
        userId,
        ChatMessage(
          id: '',
          role: ChatRole.user,
          content: message,
          createdAt: DateTime.now(),
        ),
      );

      final mindContext = ref.read(mindContextProvider);
      final history = _recentTurns();

      final aiService = ref.read(aiServiceProvider);
      final result = await aiService.chat(
        message,
        contextHints: mindContext,
        history: history,
      );

      await repo.addMessage(
        userId,
        ChatMessage(
          id: '',
          role: ChatRole.assistant,
          content: result.answer.isEmpty ? '(no answer)' : result.answer,
          suggestedTasks: result.suggestedTasks,
          suggestedMemories: result.suggestedMemories,
          createdAt: DateTime.now(),
        ),
      );
    } finally {
      ref.read(chatSendingProvider.notifier).state = false;
    }
  }

  /// Builds prior turns from the last 10 messages (excluding nothing yet).
  List<Map<String, String>> _recentTurns() {
    final messages = ref.read(chatMessagesProvider).valueOrNull ?? const [];
    final last = messages.length > 10
        ? messages.sublist(messages.length - 10)
        : messages;
    return last
        .map((m) => {
              'role': m.role == ChatRole.user ? 'user' : 'assistant',
              'content': m.content,
            })
        .toList();
  }

  Future<void> clear() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    await ref.read(chatRepositoryProvider).clearChat(userId);
  }
}