import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/tracker_entry_model.dart';

class TrackerEntryRepository {
  final FirebaseFirestore _firestore;

  TrackerEntryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _entriesCollection(
          String userId, String projectId, String trackerId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('projects')
          .doc(projectId)
          .collection('trackers')
          .doc(trackerId)
          .collection('tracker_entries');

  Future<List<TrackerEntry>> getEntries(
      String userId, String projectId, String trackerId) async {
    final snapshot = await _entriesCollection(userId, projectId, trackerId)
        .orderBy('order')
        .get();
    return snapshot.docs.map((doc) => TrackerEntry.fromDocument(doc)).toList();
  }

  Future<TrackerEntry> createEntry(String userId, String projectId,
      String trackerId, TrackerEntry entry) async {
    final docRef = await _entriesCollection(userId, projectId, trackerId)
        .add(entry.toFirestore());
    final snapshot = await docRef.get();
    return TrackerEntry.fromDocument(snapshot);
  }

  Future<void> updateEntry(String userId, String projectId, String trackerId,
      TrackerEntry entry) async {
    await _entriesCollection(userId, projectId, trackerId)
        .doc(entry.id)
        .update(entry.toFirestore());
  }

  Future<void> deleteEntry(String userId, String projectId, String trackerId,
      String entryId) async {
    await _entriesCollection(userId, projectId, trackerId)
        .doc(entryId)
        .delete();
  }

  Future<void> reorderEntries(String userId, String projectId,
      String trackerId, List<String> orderedIds) async {
    final batch = _firestore.batch();
    final col = _entriesCollection(userId, projectId, trackerId);
    for (int i = 0; i < orderedIds.length; i++) {
      batch.update(col.doc(orderedIds[i]), {'order': i + 1});
    }
    await batch.commit();
  }
}
