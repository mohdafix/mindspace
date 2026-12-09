import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindspace/core/models/project_flow_model.dart';

class ProjectFlowRepository {
  final FirebaseFirestore _firestore;

  ProjectFlowRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _flowCollection(
          String userId, String projectId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('projects')
          .doc(projectId)
          .collection('project_flow');

  Future<List<ProjectFlowStage>> getFlowStages(
      String userId, String projectId) async {
    final snapshot =
        await _flowCollection(userId, projectId).orderBy('order').get();
    return snapshot.docs.map((doc) => ProjectFlowStage.fromDocument(doc)).toList();
  }

  /// Creates the default 6-stage flow for a new project.
  Future<void> createDefaultFlow(String userId, String projectId) async {
    final batch = _firestore.batch();
    final col = _flowCollection(userId, projectId);
    for (final stageData in ProjectFlowStage.defaultFlowFirestore) {
      batch.set(col.doc(), stageData);
    }
    await batch.commit();
  }

  Future<ProjectFlowStage> addFlowStage(
      String userId, String projectId, ProjectFlowStage stage) async {
    final docRef = await _flowCollection(userId, projectId).add(stage.toFirestore());
    final snapshot = await docRef.get();
    return ProjectFlowStage.fromDocument(snapshot);
  }

  Future<void> updateFlowStage(
      String userId, String projectId, ProjectFlowStage stage) async {
    await _flowCollection(userId, projectId)
        .doc(stage.id)
        .update(stage.toFirestore());
  }

  Future<void> deleteFlowStage(
      String userId, String projectId, String stageId) async {
    await _flowCollection(userId, projectId).doc(stageId).delete();
  }

  /// Persists a new order for flow stages by updating each stage's `order` field.
  Future<void> reorderFlowStages(
      String userId, String projectId, List<String> orderedIds) async {
    final batch = _firestore.batch();
    final col = _flowCollection(userId, projectId);
    for (int i = 0; i < orderedIds.length; i++) {
      batch.update(col.doc(orderedIds[i]), {'order': i + 1});
    }
    await batch.commit();
  }

  /// Creates flow stages from a list of maps (AI-proposed custom flow).
  Future<void> createCustomFlow(
      String userId, String projectId, List<Map<String, dynamic>> stages) async {
    final batch = _firestore.batch();
    final col = _flowCollection(userId, projectId);
    final now = Timestamp.fromDate(DateTime.now());
    for (final stage in stages) {
      batch.set(col.doc(), {
        'order': stage['order'] ?? stages.indexOf(stage) + 1,
        'label': stage['label'] ?? '',
        'status': 'pending',
        'created_at': now,
      });
    }
    await batch.commit();
  }
}
