import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/tracker_model.dart';

class TrackerRepository {
  final FirebaseFirestore _firestore;

  TrackerRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _trackersCollection(
          String userId, String projectId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('projects')
          .doc(projectId)
          .collection('trackers');

  Future<List<Tracker>> getTrackers(String userId, String projectId) async {
    final snapshot = await _trackersCollection(userId, projectId)
        .orderBy('order')
        .get();
    return snapshot.docs.map((doc) => Tracker.fromDocument(doc)).toList();
  }

  Future<Tracker> createTracker(
      String userId, String projectId, Tracker tracker) async {
    final docRef = await _trackersCollection(userId, projectId)
        .add(tracker.toFirestore());
    final snapshot = await docRef.get();
    return Tracker.fromDocument(snapshot);
  }

  Future<void> updateTracker(
      String userId, String projectId, Tracker tracker) async {
    await _trackersCollection(userId, projectId)
        .doc(tracker.id)
        .update(tracker.toFirestore());
  }

  Future<void> deleteTracker(
      String userId, String projectId, String trackerId) async {
    await _trackersCollection(userId, projectId).doc(trackerId).delete();
  }

  Future<void> reorderTrackers(
      String userId, String projectId, List<String> orderedIds) async {
    final batch = _firestore.batch();
    final col = _trackersCollection(userId, projectId);
    for (int i = 0; i < orderedIds.length; i++) {
      batch.update(col.doc(orderedIds[i]), {'order': i + 1});
    }
    await batch.commit();
  }

  /// Calculates and updates completion_percent for a specific tracker
  /// based on its entries. Returns the new completion percent.
  Future<double> recalculateTrackerCompletion(
      String userId, String projectId, String trackerId, String format,
      List<String> statusOptions) async {
    final entriesSnap = await _firestore
        .collection('users')
        .doc(userId)
        .collection('projects')
        .doc(projectId)
        .collection('trackers')
        .doc(trackerId)
        .collection('tracker_entries')
        .get();

    if (entriesSnap.docs.isEmpty) return 0.0;
    final total = entriesSnap.docs.length;
    int done = 0;

    final finalStatus =
        statusOptions.isNotEmpty ? statusOptions.last : 'Done';

    for (final doc in entriesSnap.docs) {
      final data = doc.data();
      switch (format) {
        case 'checklist':
          if (data['is_done'] == true) done++;
          break;
        case 'status_list':
        case 'progress_list':
          if (data['status'] == finalStatus) done++;
          break;
        case 'table':
        case 'custom':
          final tableData = data['data'] as Map?;
          if (tableData != null && tableData['status'] == finalStatus) done++;
          break;
      }
    }

    final percent = (done / total) * 100.0;
    await _trackersCollection(userId, projectId)
        .doc(trackerId)
        .update({'completion_percent': percent});
    return percent;
  }

  /// Recalculates and updates project.progress_value as average of all tracker completions.
  Future<double> recalculateProjectProgress(
      String userId, String projectId) async {
    final trackers = await getTrackers(userId, projectId);
    if (trackers.isEmpty) return 0.0;
    final avg = trackers.fold(0.0, (acc, t) => acc + t.completionPercent) /
        trackers.length;
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('projects')
        .doc(projectId)
        .update({
      'progress_value': avg,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    return avg;
  }
}
