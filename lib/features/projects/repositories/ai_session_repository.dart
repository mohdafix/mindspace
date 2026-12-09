import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/ai_session_model.dart';
import 'package:mindspace/core/models/pending_change_model.dart';

class AiSessionRepository {
  final FirebaseFirestore _firestore;

  AiSessionRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _sessionsCollection(
          String userId, String projectId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('projects')
          .doc(projectId)
          .collection('ai_sessions');

  CollectionReference<Map<String, dynamic>> _changesCollection(
          String userId, String projectId, String sessionId) =>
      _sessionsCollection(userId, projectId)
          .doc(sessionId)
          .collection('pending_changes');

  Future<AiSession> createSession(
      String userId, String projectId, AiSession session) async {
    final docRef =
        await _sessionsCollection(userId, projectId).add(session.toFirestore());
    final snapshot = await docRef.get();
    return AiSession.fromDocument(snapshot);
  }

  Future<void> updateSession(
      String userId, String projectId, AiSession session) async {
    await _sessionsCollection(userId, projectId)
        .doc(session.id)
        .set(session.toFirestore(), SetOptions(merge: true));
  }

  Future<AiSession?> getSession(
      String userId, String projectId, String sessionId) async {
    final doc =
        await _sessionsCollection(userId, projectId).doc(sessionId).get();
    if (!doc.exists) return null;
    return AiSession.fromDocument(doc);
  }

  Future<PendingChange> addPendingChange(String userId, String projectId,
      String sessionId, PendingChange change) async {
    final docRef = await _changesCollection(userId, projectId, sessionId)
        .add(change.toFirestore());
    final snapshot = await docRef.get();
    return PendingChange.fromDocument(snapshot);
  }

  Future<PendingChange> addStandalonePendingChange(
      String userId, String projectId, PendingChange change) async {
    final docRef = await _firestore
        .collection('users')
        .doc(userId)
        .collection('projects')
        .doc(projectId)
        .collection('pending_changes')
        .add(change.toFirestore());
    final snapshot = await docRef.get();
    return PendingChange.fromDocument(snapshot);
  }

  /// Accepts or rejects a pending change. Never auto-deletes — sets resolved status.
  Future<void> resolvePendingChange(String userId, String projectId,
      String sessionId, String changeId, bool accepted) async {
    await _changesCollection(userId, projectId, sessionId).doc(changeId).update({
      'status': accepted ? 'accepted' : 'rejected',
      'resolved_at': Timestamp.fromDate(DateTime.now()),
      'resolved_by': accepted ? 'user_accepted' : 'user_rejected',
    });
  }

  /// Returns all PENDING (unresolved) changes across all sessions for a project.
  Future<List<PendingChange>> getPendingChanges(
      String userId, String projectId) async {
    final sessionsSnap = await _sessionsCollection(userId, projectId).get();
    final List<PendingChange> allChanges = [];
    for (final sessionDoc in sessionsSnap.docs) {
      final changesSnap = await _changesCollection(userId, projectId, sessionDoc.id)
          .where('status', isEqualTo: 'pending')
          .get();
      allChanges
          .addAll(changesSnap.docs.map((d) => PendingChange.fromDocument(d)));
    }
    
    final standaloneSnap = await _firestore
        .collection('users')
        .doc(userId)
        .collection('projects')
        .doc(projectId)
        .collection('pending_changes')
        .where('status', isEqualTo: 'pending')
        .get();
    allChanges.addAll(standaloneSnap.docs.map((d) => PendingChange.fromDocument(d)));

    return allChanges;
  }
}
