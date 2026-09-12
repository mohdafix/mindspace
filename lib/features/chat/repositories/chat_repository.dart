import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/features/chat/models/chat_message_model.dart';

class ChatRepository {
  CollectionReference<Map<String, dynamic>> _messages(String userId) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('chat_messages');

  /// Streams all chat messages newest-first (or oldest-first sorted display-side).
  Stream<List<ChatMessage>> watchMessages(String userId) {
    return _messages(userId)
        .orderBy('created_at', descending: false)
        .limit(200)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromFirestore(doc.id, doc.data()))
            .toList());
  }

  Future<void> addMessage(String userId, ChatMessage message) async {
    await _messages(userId).add(message.toFirestore());
  }

  Future<void> clearChat(String userId) async {
    final snapshot = await _messages(userId).get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }
}