import 'package:cloud_firestore/cloud_firestore.dart';

/// Persists the user's home dashboard section order in Firestore.
class HomeLayoutRepository {
  final FirebaseFirestore _firestore;

  HomeLayoutRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      _firestore.collection('users').doc(userId).collection('settings').doc('home');

  Future<List<String>> getSectionOrder(String userId) async {
    final snap = await _doc(userId).get();
    final raw = snap.data()?['home_section_order'];
    if (raw is List) return raw.whereType<String>().toList();
    return const [];
  }

  Future<void> setSectionOrder(String userId, List<String> order) async {
    await _doc(userId).set({
      'home_section_order': order,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}